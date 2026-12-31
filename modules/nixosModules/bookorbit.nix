{inputs, ...}: {
  flake.nixosModules.bookorbit = {
    config,
    pkgs,
    lib,
    ...
  }: {
    options.bookorbit.enable = lib.mkEnableOption "Enable bookorbit";

    config = lib.mkIf config.bookorbit.enable {
      sops.secrets."bookorbit-env" = {
        owner = "bookorbit";
        restartUnits = ["bookorbit.service" "bookorbit-migrate.service"];
      };

      systemd.tmpfiles.settings.bookorbit."/srv/data/bookorbit".d = {
        user = "bookorbit";
        group = "bookorbit";
        mode = "0750";
      };

      services.bookorbit = {
        enable = true;
        package = pkgs.unstable.bookorbit;
        environment = {
          APP_URL = "https://read.fschwickerath.de";
        };
        environmentFile = config.sops.secrets."bookorbit-env".path;
      };

      services.traefik.dynamicConfigOptions = {
        http = {
          services.bookorbitService.loadBalancer.servers = [
            {
              url = "http://127.0.0.1:3000";
            }
          ];
          routers.bookorbitRouter = {
            entryPoints = ["websecure"];
            rule = "Host(`read.fschwickerath.de`)";
            service = "bookorbitService";
            tls.certResolver = "resolver";
            middlewares = ["chainNoAuth"];
          };

          routers.bookorbitApiRouter = {
            entryPoints = ["websecure"];
            rule = "Host(`read.fschwickerath.de`) && PathPrefix(`/api/`)";
            priority = 100;
            service = "bookorbitService";
            tls.certResolver = "resolver";
            middlewares = ["chainNoAnubis"];
          };
        };
      };

      borgbackup.sourcePaths = ["/var/lib/bookorbit/" "/srv/data/bookorbit/"];
    };
  };
}
