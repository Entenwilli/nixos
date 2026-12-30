{inputs, ...}: {
  flake.nixosModules.mailserver = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.mailserver;
    domain = "fschwickerath.de";

    mtaStsPolicy = ''
      version: STSv1
      mode: enforce
      mx: ${cfg.fqdn}
      max_age: 604800
    '';

    autoconfigXml = ''
      <?xml version="1.0" encoding="UTF-8"?>
      <clientConfig version="1.1">
        <emailProvider id="${domain}">
          <domain>${domain}</domain>
          <displayName>${domain}</displayName>
          <displayShortName>${domain}</displayShortName>
          <incomingServer type="imap">
            <hostname>${cfg.fqdn}</hostname>
            <port>993</port>
            <socketType>SSL</socketType>
            <username>%EMAILADDRESS%</username>
            <authentication>password-cleartext</authentication>
          </incomingServer>
          <outgoingServer type="smtp">
            <hostname>${cfg.fqdn}</hostname>
            <port>465</port>
            <socketType>SSL</socketType>
            <username>%EMAILADDRESS%</username>
            <authentication>password-cleartext</authentication>
          </outgoingServer>
        </emailProvider>
      </clientConfig>
    '';

    staticRoot = pkgs.runCommand "mail-static-files" {} ''
      mkdir -p $out/.well-known $out/mail
      cp ${pkgs.writeText "mta-sts.txt" mtaStsPolicy} $out/.well-known/mta-sts.txt
      cp ${pkgs.writeText "config-v1.1.xml" autoconfigXml} $out/mail/config-v1.1.xml
    '';
  in {
    imports = [inputs.nixos-mailserver.nixosModules.default];

    options.mail.enable = lib.mkEnableOption "the mail server for ${domain}";

    config = lib.mkIf config.mail.enable {
      sops.secrets = {
        "mail-felix-password-hash" = {};
        "dkim-mail-private-key" = {
          owner = "rspamd";
          restartUnits = ["rspamd.service"];
        };
        "acme-tsig-secret" = {};
      };

      sops.templates."acme-rfc2136.env".content = ''
        RFC2136_NAMESERVER=127.0.0.1:5353
        RFC2136_TSIG_ALGORITHM=hmac-sha256.
        RFC2136_TSIG_KEY=acme
        RFC2136_TSIG_SECRET=${config.sops.placeholder."acme-tsig-secret"}
        RFC2136_PROPAGATION_TIMEOUT=600
      '';

      security.acme = {
        acceptTerms = true;
        defaults.email = "admin@${domain}";
        certs.${cfg.fqdn} = {
          dnsProvider = "rfc2136";
          environmentFile = config.sops.templates."acme-rfc2136.env".path;
        };
      };

      systemd.services."acme-${cfg.fqdn}" = lib.mkIf (cfg.x509.useACMEHost != null) {
        wants = ["knot.service"];
        after = ["knot.service"];
      };

      mailserver = {
        enable = true;
        stateVersion = 5;
        fqdn = "box.${domain}";
        domains = [domain];
        systemContact = "admin@${domain}";

        x509.useACMEHost = cfg.fqdn;

        listeners.submission.enable = true;

        accounts."felix@${domain}" = {
          hashedPasswordFile = config.sops.secrets."mail-felix-password-hash".path;
          aliases = [
            "admin@${domain}"
            "abuse@${domain}"
            "postmaster@${domain}"
          ];
          catchAll = [domain];
          sieveScript = ''
            require ["fileinto"];

            if address :localpart :is "to" "felix+personal" {
              fileinto "Personal";
            }
          '';
        };

        mailboxes = {
          Trash = {
            auto = "no";
            special_use = "\\Trash";
            fts_autoindex = false;
          };
          Spam = {
            auto = "subscribe";
            special_use = "\\Junk";
            fts_autoindex = false;
          };
          Drafts = {
            auto = "subscribe";
            special_use = "\\Drafts";
          };
          Sent = {
            auto = "subscribe";
            special_use = "\\Sent";
          };
          Archive = {
            auto = "subscribe";
            special_use = "\\Archive";
          };
        };

        dkim.domains.${domain}.selectors.mail.keyFile = config.sops.secrets."dkim-mail-private-key".path;
      };

      services.unbound = {
        enable = true;
        resolveLocalQueries = true;
        settings.server.interface = ["127.0.0.1" "::1"];
      };

      services.static-web-server = {
        enable = true;
        listen = "127.0.0.1:8787";
        root = staticRoot;
        configuration.general.ignore-hidden-files = false;
      };

      services.traefik.dynamicConfigOptions.http = {
        services.mailStaticService.loadBalancer.servers = [
          {
            url = "http://127.0.0.1:8787";
          }
        ];
        routers.mailStaticRouter = {
          entryPoints = ["websecure"];
          rule = "Host(`mta-sts.${domain}`) || Host(`autoconfig.${domain}`)";
          service = "mailStaticService";
          tls.certResolver = "resolver";
          middlewares = ["chainNoAuth"];
        };
      };

      borgbackup.sourcePaths = [
        cfg.storage.path
        "/var/lib/rspamd/"
      ];
    };
  };
}
