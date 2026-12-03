{
  inputs,
  lib,
  ...
}: {
  flake.homeManagerModules.spotify = {
    pkgs,
    config,
    ...
  }: let
    spicetifyPkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  in {
    imports = [inputs.spicetify-nix.homeManagerModules.default];

    options = {
      spotify.enable = lib.mkEnableOption "Enables Spotify";
    };

    config = lib.mkIf config.spotify.enable {
      programs.spicetify = {
        enable = true;
        theme = spicetifyPkgs.themes.catppuccin;
        colorScheme = "mocha";

        enabledExtensions = with spicetifyPkgs.extensions; [
          fullAppDisplay
          sectionMarker
          sessionStats
        ];

        enabledCustomApps = with spicetifyPkgs.apps; [
          lyricsPlus
        ];
      };

      home.persistence."/persistent".directories = lib.mkIf config.impermanence.enable [
        ".config/spotify"
        ".cache/spotify"
      ];

      xdg.desktopEntries.spotify = {
        type = "Application";
        name = "Spotify";
        genericName = "Music Player";
        icon = "spotify-client";
        exec = "spotify --force_low_power_gpu --enable-features=UseOzonePlatform --ozone-platform=wayland %U";
        terminal = false;
        mimeType = ["x-scheme-handler/spotify"];
        categories = ["Audio" "Music" "Player" "AudioVideo"];
      };
    };
  };
}
