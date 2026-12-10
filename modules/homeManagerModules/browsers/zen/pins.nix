{
  inputs,
  lib,
  ...
}: {
  flake.homeManagerModules.zen-browser-pins = {
    pkgs,
    config,
    ...
  }: {
    config = lib.mkIf config.zen-browser.enable {
      programs.zen-browser.profiles.default = {
        pinsForce = true;
        pins = let
          workspaces = config.programs.zen-browser.profiles.default.spaces;
        in {
          # Always present
          timetracking = {
            workspace = workspaces.default.id;
            url = "https://time.fschwickerath.de";
            isEssential = true;
            position = 101;
          };
          dashboard = {
            workspace = workspaces.default.id;
            url = "https://dashboard.fschwickerath.de";
            isEssential = true;
            position = 102;
          };
          wanikani = {
            workspace = workspaces.default.id;
            url = "https://wanikani.com";
            isEssential = true;
            position = 103;
          };

          # Study pins
          illias = {
            workspace = workspaces.study.id;
            url = "https://ilias.studium.kit.edu";
            position = 200;
          };

          # Japanese pins
          asbplayer = {
            workspace = workspaces.japanese.id;
            url = "https://app.asbplayer.dev";
            position = 300;
          };
          natively = {
            workspace = workspaces.japanese.id;
            url = "https://learnnatively.com";
            position = 301;
          };
          wanitrack = {
            workspace = workspaces.japanese.id;
            url = "https://wanitrack.com";
            position = 302;
          };
        };
      };
    };
  };
}
