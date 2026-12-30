{...}: {
  flake.nixosModules.kobodl = {
    pkgs,
    config,
    lib,
    ...
  }: {
    environment.systemPackages = lib.optionals (!config.focusedMode.enable) [
      pkgs.kobodl
    ];

    environment.persistence."/persistent".users.felix.files = lib.mkIf config.impermanence.enable [
      ".config/kobodl.json"
    ];
  };
}
