{...}: {
  flake.nixosModules.traefik = {
    config,
    lib,
    ...
  }: let
    cfg = config.traefik;
  in {
    options.traefik = {
      enable = lib.mkEnableOption "Enable traefik";
      dashboard.enable = lib.mkEnableOption "the traefik dashboard at traefik.fschwickerath.de (basic auth)";
      anubis.enable = lib.mkEnableOption "Anubis bot protection in the chainNoAuth middleware chain";
    };

    config = lib.mkIf cfg.enable (lib.mkMerge [
      {
        services.traefik = {
          enable = true;

          staticConfigOptions = {
            entryPoints = {
              web = {
                address = ":80";
                asDefault = true;
                http.redirections.entrypoint = {
                  to = "websecure";
                  scheme = "https";
                };
              };

              websecure = {
                address = ":443";
                asDefault = true;
                http.tls.certResolver = "resolver";
                transport.respondingTimeouts.readTimeout = 0;
              };

              metrics.address = "127.0.0.1:8082";
            };

            accessLog = {
              format = "common";
              fields = {
                defaultMode = "keep";
                headers.defaultMode = "keep";
              };
            };

            log = {
              level = "TRACE";
              filePath = "${config.services.traefik.dataDir}/traefik.log";
              format = "json";
            };

            certificatesResolvers.resolver.acme = {
              email = "admin@fschwickerath.de";
              storage = "${config.services.traefik.dataDir}/acme.json";
              tlsChallenge = {};
            };

            api.dashboard = cfg.dashboard.enable;

            metrics.prometheus = {
              entryPoint = "metrics";
              addEntryPointsLabels = true;
              addRoutersLabels = true;
              addServicesLabels = true;
            };
          };

          dynamicConfigOptions = {
            tls.options.default = {
              minVersion = "VersionTLS13";
              curvePreferences = [
                "X25519MLKEM768"
                "SecP384r1MLKEM1024"
                "SecP256r1MLKEM768"
                "X25519"
                "CurveP384"
              ];
            };

            http.middlewares = {
              secureHeaders.headers = {
                accessControlAllowMethods = ["GET" "PUT" "OPTIONS"];
                accessControlMaxAge = 100;
                hostsProxyHeaders = ["X-Forwarded-Host" "X-Forwarded-For"];
                stsSeconds = 63072000;
                stsIncludeSubdomains = true;
                stsPreload = true;
                forceSTSHeader = true;
                customFrameOptionsValue = "allow-from https:fschwickerath.de";
                contentTypeNosniff = true;
                browserXssFilter = true;
                referrerPolicy = "same-origin";
                permissionsPolicy = "camera=(), microphone=(), geolocation=(), payment=(), usb=(), vr=()";
                contentSecurityPolicy = "frame-ancestors '*.fschwickerath.de:*';object-src 'none';";
                customResponseHeaders = {
                  X-Robots-Tag = "none,noarchive,nosnippet,notranslate,noimageindex,";
                  server = "";
                  X-Forwarded-Proto = "https";
                };
              };

              rateLimiting = {
                rateLimit = {
                  average = 250;
                  burst = 50;
                };
              };

              redirectToHTTPS = {
                redirectScheme = {
                  scheme = "https";
                  permanent = true;
                };
              };

              compressTraffic = {
                compress = {};
              };

              chainNoAuth = {
                chain = {
                  middlewares =
                    [
                      "rateLimiting"
                      "redirectToHTTPS"
                    ]
                    ++ lib.optional cfg.anubis.enable "anubis"
                    ++ [
                      "secureHeaders"
                      "compressTraffic"
                    ];
                };
              };

              chainNoAnubis = {
                chain = {
                  middlewares = [
                    "rateLimiting"
                    "redirectToHTTPS"
                    "secureHeaders"
                    "compressTraffic"
                  ];
                };
              };
            };
          };
        };

        borgbackup.sourcePaths = ["/var/lib/traefik/"];
      }

      (lib.mkIf cfg.dashboard.enable {
        sops.secrets."traefik-basic-auth" = {
          owner = "traefik";
          restartUnits = ["traefik.service"];
        };

        services.traefik.dynamicConfigOptions.http = {
          routers.dashboard = {
            entryPoints = ["websecure"];
            rule = "Host(`traefik.fschwickerath.de`)";
            service = "api@internal";
            tls.certResolver = "resolver";
            middlewares = ["chainRequireAuth"];
          };

          middlewares = {
            auth.basicAuth.usersFile = config.sops.secrets."traefik-basic-auth".path;

            chainRequireAuth.chain.middlewares = [
              "rateLimiting"
              "redirectToHTTPS"
              "auth"
              "secureHeaders"
              "compressTraffic"
            ];
          };
        };
      })

      (lib.mkIf cfg.anubis.enable {
        services.anubis.instances."" = {
          settings = {
            BIND_NETWORK = "tcp";
            BIND = "127.0.0.1:8923";
            METRICS_BIND_NETWORK = "tcp";
            METRICS_BIND = "127.0.0.1:8924";
            TARGET = " ";
            PUBLIC_URL = "https://anubis.fschwickerath.de";
            REDIRECT_DOMAINS = "fschwickerath.de,*.fschwickerath.de";
            COOKIE_DOMAIN = "fschwickerath.de";
            WEBMASTER_EMAIL = "admin@fschwickerath.de";
          };
        };

        services.traefik.dynamicConfigOptions.http = {
          services.anubisService.loadBalancer.servers = [
            {
              url = "http://127.0.0.1:8923";
            }
          ];

          routers.anubis = {
            entryPoints = ["websecure"];
            rule = "Host(`anubis.fschwickerath.de`)";
            service = "anubisService";
            tls.certResolver = "resolver";
            middlewares = ["chainNoAnubis"];
          };

          middlewares.anubis.forwardAuth.address = "http://127.0.0.1:8923/.within.website/x/cmd/anubis/api/check";
        };
      })
    ]);
  };
}
