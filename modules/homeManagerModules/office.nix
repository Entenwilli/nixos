{...}: {
  flake.homeManagerModules.office = {
    pkgs,
    config,
    lib,
    ...
  }: {
    options = {
      office.enable = lib.mkEnableOption "Enable office tools";
    };
    config = lib.mkIf config.office.enable {
      home.packages = with pkgs; [
        thunderbird
        # FIXME: Switch to Electron 45 when obsidian supports it
        (obsidian.override {electron = electron_43;})
        pympress
      ];
    };
  };
}
