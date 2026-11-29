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
    config = lib.mkIf config.zen-browser.enable {
      programs.zen-browser.profiles.default = {
        extensions.packages = with pkgs.nur.repos.rycee.firefox-addons; [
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
