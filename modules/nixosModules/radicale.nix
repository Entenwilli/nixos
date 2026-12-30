{...}: {
  flake.nixosModules.radicale = {
    config,
    lib,
    ...
  }: {
    options.radicale.enable = lib.mkEnableOption "Radicale CalDAV/CardDAV at box.fschwickerath.de";

    config = lib.mkIf config.radicale.enable {
      sops.templates."radicale-htpasswd" = {
        owner = "radicale";
        restartUnits = ["radicale.service"];
        content = lib.concatStrings (lib.mapAttrsToList (name: _: ''
            ${name}:${config.sops.placeholder."mail-${lib.head (lib.splitString "@" name)}-password-hash"}
          '')
          config.mailserver.accounts);
      };

      services.radicale = {
        enable = true;
        settings = {
          server.hosts = ["127.0.0.1:5232"];
          auth = {
            type = "htpasswd";
            htpasswd_filename = config.sops.templates."radicale-htpasswd".path;
            htpasswd_encryption = "autodetect";
          };
          rights.type = "owner_only";
          storage.filesystem_folder = "/var/lib/radicale/collections";
        };
      };

      services.traefik.dynamicConfigOptions.http = {
        services.radicaleService.loadBalancer.servers = [
          {
            url = "http://127.0.0.1:5232";
          }
        ];
        routers.radicaleRouter = {
          entryPoints = ["websecure"];
          rule = "Host(`box.fschwickerath.de`)";
          service = "radicaleService";
          tls.certResolver = "resolver";
          middlewares = ["chainNoAuth"];
        };
      };

      borgbackup.sourcePaths = ["/var/lib/radicale/"];
    };
  };
}
