{...}: {
  flake.homeManagerModules.impermanence = {
    pkgs,
    config,
    lib,
    ...
  }: {
    options = {
      impermanence.enable = lib.mkEnableOption "Enable impermanence";
    };

    config = lib.mkIf config.impermanence.enable {
      xdg.userDirs = let
        home = config.home.homeDirectory;
      in {
        enable = true;
        setSessionVariables = false;
        desktop = home;
        documents = "${home}/documents";
        download = "${home}/downloads";
        music = "${home}/music";
        pictures = "${home}/pictures";
        projects = "${home}/development";
        publicShare = home;
        templates = home;
        videos = home;
      };

      home.persistence."/persistent" = {
        hideMounts = true;
        directories = [
          ".config/ffxiv-teamcraft/"
          ".android"
          ".factorio"
          ".ssh"
          ".xlcore"
          ".gnupg"
          "development"
          "documents"
          "downloads"
          "general"
          "music"
          "nixos"
          "pictures"
          ".thunderbird"
          ".config/syncthing"
          ".nix-csp-wine"
          ".local/share/Anki2"
          ".local/share/zoxide"
          ".local/share/nix"
          ".local/share/nvim"
          ".local/share/krita"
          ".local/state/wireplumber"
          ".config/fcitx5"
          ".config/helium"
          ".config/net.imput.helium"
          ".cache/net.imput.helium"
          ".config/obsidian"
          ".config/easyeffects"
          ".config/keepassxc"
          ".config/OpenTabletDriver"
          ".eclipse/org.eclipse.platform_4.39"
          ".config/StardewValley"
          ".config/Vencord"
          ".config/vesktop"
          ".config/discord"
          ".config/Element"
          ".wine-csp"
          ".local/share/cspenguin"
          ".local/share/PrismLauncher"
          ".var/app/com.core447.StreamController"
          ".config/zen"
          ".mozilla"
          ".local/share/bemoji"
          ".config/qt6ct"
          ".local/share/Steam"
          ".local/share/fish"
          ".local/share/shiori"
          ".local/share/qBittorrent"
          ".config/qBittorrent"
          ".config/unity3d/Ludeon Studios/RimWorld by Ludeon Studios/"
          ".config/unity3d/Vedal/Abandoned Archive/"
          ".zotero"

          ".local/share/JetBrains"
          ".cache/JetBrains"
          ".config/JetBrains"
          ".java/.userPrefs/jetbrains"

          ".local/share/Wonderdraft"
          ".config/session"
          ".config/Ryujinx"
          ".config/solidtime"
          ".config/TeamSpeak"
          ".local/share/direnv"

          ".claude"
          ".config/Claude"

          ".config/entenshell"

          ".local/share/osu"
        ];
        files = [
          ".claude.json"
          "start-webcam"
          ".config/gtk-3.0/bookmarks"
          ".local/share/applications/clipstudio.desktop"
          ".local/share/applications/clipstudiopaint.desktop"
          {
            file = ".config/kritadisplayrc";
            method = "symlink";
          }
          {
            file = ".config/kritarc";
            method = "symlink";
          }
          {
            file = ".local/state/dolphinstaterc";
            method = "symlink";
          }
          {
            file = ".config/filetypesrc";
            method = "symlink";
          }
          {
            file = ".config/kritashortcutsrc";
            method = "symlink";
          }
          ".config/sops/age/keys.txt"
          ".cache/keepassxc/keepassxc.ini"
          ".local/state/lazygit/state.yml"
          ".cache/rofi-entry-history.txt"
          ".cache/rofi3.druncache"
          {
            file = ".config/dolphinrc";
            method = "symlink";
          }
          {
            file = ".local/share/user-places.xbel";
            method = "symlink";
          }
          ".local/share/kxmlgui5/dolphin/dolphinui.rc"
          ".config/mpv/script-opts/subs2srs.conf"
          ".config/qView/qView.conf"
        ];
      };
    };
  };
}
