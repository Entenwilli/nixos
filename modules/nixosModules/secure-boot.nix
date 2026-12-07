{inputs, ...}: {
  flake.nixosModules.secure-boot = {
    config,
    lib,
    pkgs,
    ...
  }: let
    pkiBundle = "/var/lib/sbctl";
  in {
    imports = [
      inputs.lanzaboote.nixosModules.lanzaboote
    ];

    options = {
      secureBoot.enable = lib.mkEnableOption "Secure Boot using lanzaboote (replaces systemd-boot)";
    };

    config = lib.mkMerge [
      {
        environment.systemPackages = [pkgs.sbctl];

        environment.persistence."/persistent".directories = lib.mkIf config.impermanence.enable [
          pkiBundle
        ];
      }

      (lib.mkIf config.secureBoot.enable {
        boot.loader.systemd-boot.enable = lib.mkForce false;

        boot.lanzaboote = {
          enable = true;
          inherit pkiBundle;
        };
      })
    ];
  };
}
