{inputs, ...}: {
  flake.nixosModules.macro-tracker = {
    config,
    pkgs,
    lib,
    ...
  }: let
    port = 27560;
  in {
    imports = [inputs.macro-tracker.nixosModules.default];

    options.macro-tracker.enable = lib.mkEnableOption "Enable macro-tracker";

    config = lib.mkIf config.macro-tracker.enable {
      services.macro-tracker = {
        enable = true;
        package = inputs.macro-tracker.packages.${pkgs.stdenv.hostPlatform.system}.default;
        host = "127.0.0.1";
        inherit port;
      };

      services.traefik.dynamicConfigOptions = {
        http = {
          services.macrosService.loadBalancer.servers = [
            {
              url = "http://127.0.0.1:${toString port}";
            }
          ];
          routers.macrosRouter = {
            entryPoints = ["websecure"];
            rule = "Host(`macros.fschwickerath.de`)";
            service = "macrosService";
            tls.certResolver = "resolver";
            middlewares = ["chainNoAuth"];
          };

          routers.macrosApiRouter = {
            entryPoints = ["websecure"];
            rule = "Host(`macros.fschwickerath.de`) && PathPrefix(`/api/`)";
            priority = 100;
            service = "macrosService";
            tls.certResolver = "resolver";
            middlewares = ["chainNoAnubis"];
          };
        };
      };

      borgbackup.sourcePaths = ["/var/lib/macro-tracker/"];
    };
  };
}
