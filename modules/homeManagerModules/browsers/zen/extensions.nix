{
  inputs,
  lib,
  ...
}: {
  flake.homeManagerModules.zen-browser-extensions = {
    pkgs,
    config,
    ...
  }: {
    config = let
      extensions = with pkgs.nur.repos.rycee.firefox-addons; [
        ublock-origin
        dearrow
        web-clipper-obsidian
        keepassxc-browser
        languagetool
        leechblock-ng
        sponsorblock
        tampermonkey
        youtube-recommended-videos # Unhook
        yomitan
        pkgs.asbplayer
        refined-github
        indie-wiki-buddy
      ];

      forceInstalled = builtins.listToAttrs (map (ext: {
          name = ext.addonId;
          value = {
            installation_mode = "force_installed";
            install_url = "file://${ext}/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/${ext.addonId}.xpi";
            updates_disabled = true;
            private_browsing = ext.addonId == pkgs.nur.repos.rycee.firefox-addons.leechblock-ng.addonId;
          };
        })
        extensions);
    in
      lib.mkIf config.zen-browser.enable {
        programs.zen-browser.policies.ExtensionSettings = forceInstalled;

        programs.zen-browser.profiles.default = {
          extensions.packages = extensions;

          settings = {
            "uBlock0@raymondhill.net" = {
              force = true;
              settings.selectedFilterLists = [
                "user-filters"
                "ublock-filters"
                "ublock-badware"
                "ublock-privacy"
                "ublock-unbreak"
              ];
            };
          };
        };
      };
  };
}
