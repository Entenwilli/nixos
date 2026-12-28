{lib, ...}: {
  flake.nixosModules.niri = {pkgs, ...}: {
    programs.niri = {
      enable = true;
      useNautilus = false;
    };

    services.gnome.gnome-keyring.enable = lib.mkForce false;

    xdg.portal.config.niri."org.freedesktop.impl.portal.Secret" = lib.mkForce "none";

    environment.systemPackages = with pkgs; [
      unstable.xwayland-satellite
      hyprpolkitagent
    ];

    services.gnome.gcr-ssh-agent.enable = lib.mkForce false;
  };
}
