{...}: {
  flake.homeManagerModules.focused-mode = {
    config,
    lib,
    ...
  }: {
    options = {
      focusedMode.enable = lib.mkEnableOption "focused mode: only essential tools, no browser or distractions";
    };

    config = lib.mkIf config.focusedMode.enable {
      browser.enable = lib.mkForce false;
      discord.enable = lib.mkForce false;
      calibre.enable = lib.mkForce false;
      opencode.enable = lib.mkForce false;
    };
  };
}
