{...}: {
  flake.nixosModules.traefik = {
    config,
    lib,
    ...
  }: {
    options.traefik.enable = lib.mkEnableOption "Enable traefik";

    config = lib.mkIf config.traefik.enable {
      sops.secrets."traefik-basic-auth" = {
        owner = "traefik";
        restartUnits = ["traefik.service"];
      };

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

          api.dashboard = true;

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

          http.routers.dashboard = {
            entryPoints = ["websecure"];
            rule = "Host(`traefik.fschwickerath.de`)";
            service = "api@internal";
            tls.certResolver = "resolver";
            middlewares = ["chainRequireAuth"];
          };

          http.services.anubisService.loadBalancer.servers = [
            {
              url = "http://127.0.0.1:8923";
            }
          ];

          http.routers.anubis = {
            entryPoints = ["websecure"];
            rule = "Host(`anubis.fschwickerath.de`)";
            service = "anubisService";
            tls.certResolver = "resolver";
            middlewares = ["chainNoAnubis"];
          };

          http.middlewares = {
            anubis.forwardAuth.address = "http://127.0.0.1:8923/.within.website/x/cmd/anubis/api/check";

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

            auth = {
              basicAuth = {
                usersFile = config.sops.secrets."traefik-basic-auth".path;
              };
            };

            chainNoAuth = {
              chain = {
                middlewares = [
                  "rateLimiting"
                  "redirectToHTTPS"
                  "anubis"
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

            chainRequireAuth = {
              chain = {
                middlewares = [
                  "rateLimiting"
                  "redirectToHTTPS"
                  "auth"
                  "secureHeaders"
                  "compressTraffic"
                ];
              };
            };
          };
        };
      };

      borgbackup.sourcePaths = ["/var/lib/traefik/"];
    };
  };
}
