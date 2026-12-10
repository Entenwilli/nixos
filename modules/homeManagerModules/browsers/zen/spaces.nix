{
  inputs,
  lib,
  ...
}: {
  flake.homeManagerModules.zen-browser-spaces = {
    pkgs,
    config,
    ...
  }: {
    config = lib.mkIf config.zen-browser.enable {
      programs.zen-browser.profiles.default = {
        spacesForce = true;
        spaces = {
          default = {
            name = "Default";
            position = 1000;
            icon = "📂";
          };
          study = {
            name = "Study";
            position = 2000;
            icon = "📚";
          };
          japanese = {
            name = "Japanese";
            position = 3000;
            icon = "🇯🇵";
          };
          dnd = {
            name = "D&D";
            position = 4000;
            icon = "🐉";
          };
          video = {
            name = "Video";
            position = 5000;
            icon = "🎬";
            routes."YouTube" = {
              reference = "youtube.com";
            };
          };
        };
      };
    };
  };
}
