{...}: {
  flake.nixosModules.focused-mode = {lib, ...}: {
    options = {
      focusedMode.enable = lib.mkEnableOption "focused mode: only essential tools, no browser or distractions";
    };
  };
}
