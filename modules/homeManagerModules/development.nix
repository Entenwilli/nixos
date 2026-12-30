{lib, ...}: {
  flake.homeManagerModules.development = {
    pkgs,
    config,
    ...
  }: {
    options = {
      development.enable = lib.mkEnableOption "Enable development tools";
    };

    config = lib.mkIf config.development.enable {
      # Install required packages
      home.packages = with pkgs;
        [
          cz-cli
          yarn
          gnumake
          libgcc
          cmake
          llvmPackages_latest.lldb
          valgrind
          bacon
          clippy
          rust-rover
          texliveFull
          cargo
          rustc
          openjdk17
          intellij-idea
          neovide
        ]
        ++ lib.optionals (!config.focusedMode.enable) [
          claude-code
        ];

      # Configure git
      programs.git = {
        enable = true;
        settings = {
          user.name = "Felix Schwickerath";
          user.email = "felix@fschwickerath.de";
          init.defaultBranch = "main";
          url = {
            "git@github.com:" = {
              insteadOf = ["https://github.com/" "gh:" "github:"];
            };
          };
        };

        signing.format = "ssh";
        signing.key = "~/.ssh/sign_default.pub";
        signing.signByDefault = true;
      };

      # Configure lazygit
      programs.lazygit = {
        enable = true;
        settings = {
          gui.nerdFontsVersion = "3";
          gui.shortTimeFormat = "15:04:05";
          git.overrideGpg = true;
          customCommands = [
            {
              key = "c";
              command = "git cz";
              description = "commit with commitizen";
              context = "files";
              loadingText = "opening commit tool";
              output = "terminal";
            }
          ];
        };
      };

      # Configure commitizen
      home.file.".czrc".text = ''
        {
          "path": "cz-conventional-changelog"
        }
      '';
    };
  };
}
