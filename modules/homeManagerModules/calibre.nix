{lib, ...}: {
  flake.homeManagerModules.calibre = {
    pkgs,
    config,
    ...
  }: {
    options = {
      calibre.enable = lib.mkEnableOption "Enable calibre";
    };

    config = lib.mkIf config.calibre.enable {
      home.packages = [pkgs.calibre];

      home.persistence."/persistent".directories = lib.mkIf config.impermanence.enable [
        ".config/calibre"
      ];
    };
  };
}
