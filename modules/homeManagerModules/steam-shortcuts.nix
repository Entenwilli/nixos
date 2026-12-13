{lib, ...}: {
  flake.homeManagerModules.steam-shortcuts = {
    pkgs,
    config,
    ...
  }: let
    steamRoot = "${config.xdg.dataHome}/Steam";

    steam-shortcuts = pkgs.writeShellApplication {
      name = "steam-shortcuts";
      runtimeInputs = with pkgs; [coreutils gnused gnugrep findutils];
      text = ''
        steam_root=${lib.escapeShellArg steamRoot}
        apps_dir=${lib.escapeShellArg "${config.xdg.dataHome}/applications"}
        icons_dir=${lib.escapeShellArg "${config.xdg.dataHome}/icons/hicolor"}
        mkdir -p "$apps_dir"

        # Prints the appid of a Steam-generated desktop entry (empty if it is none)
        steam_appid() {
          sed -n 's|^Exec=steam steam://rungameid/\([0-9]*\)$|\1|p' "$1"
        }

        if [ "''${1:-}" = "clean" ]; then
          for f in "$apps_dir"/*.desktop; do
            [ -f "$f" ] || continue
            if [ -n "$(steam_appid "$f")" ]; then rm -f "$f"; fi
          done
          exit 0
        fi

        vdf="$steam_root/steamapps/libraryfolders.vdf"
        [ -f "$vdf" ] || exit 0

        vdf_value() {
          sed -n "s/^[[:space:]]*\"$1\"[[:space:]]*\"\(.*\)\"[[:space:]]*$/\1/p" "$2"
        }

        declare -A installed=()
        mapfile -t libraries < <(vdf_value path "$vdf")
        for library in "''${libraries[@]}"; do
          for manifest in "$library"/steamapps/appmanifest_*.acf; do
            [ -f "$manifest" ] || continue
            appid=$(vdf_value appid "$manifest" | head -n1)
            name=$(vdf_value name "$manifest" | head -n1 | sed 's/\\"/"/g')
            [ -n "$appid" ] && [ -n "$name" ] || continue

            # Skip runtimes / compatibility tools
            case "$name" in
              Proton* | "Steam Linux Runtime"* | "Steamworks Common Redistributables" | SteamVR*) continue ;;
            esac
            installed[$appid]=1

            # Prefer the icon Steam installs for its own shortcuts, fall back to the library cache
            icon=steam
            if [ -n "$(find "$icons_dir" -name "steam_icon_$appid.*" -print -quit 2>/dev/null)" ]; then
              icon="steam_icon_$appid"
            else
              cached=$(find "$steam_root/appcache/librarycache/$appid" -maxdepth 1 -type f \
                -regextype posix-extended -regex '.*/[0-9a-f]{40}\.jpg' -print -quit 2>/dev/null || true)
              if [ -n "$cached" ]; then icon="$cached"; fi
            fi

            content="[Desktop Entry]
        Name=$name
        Comment=Play this game on Steam
        Exec=steam steam://rungameid/$appid
        Icon=$icon
        Terminal=false
        Type=Application
        Categories=Game;"

            file="$apps_dir/''${name//\//_}.desktop"
            if [ ! -f "$file" ] || [ "$(cat "$file")" != "$content" ]; then
              printf '%s\n' "$content" > "$file"
              chmod +x "$file"
            fi
          done
        done

        # Remove entries of games that are no longer installed
        for f in "$apps_dir"/*.desktop; do
          [ -f "$f" ] || continue
          appid=$(steam_appid "$f")
          if [ -n "$appid" ] && [ -z "''${installed[$appid]:-}" ]; then rm -f "$f"; fi
        done
      '';
    };
  in {
    options = {
      steamShortcuts.enable = lib.mkEnableOption "launcher entries for installed Steam games";
    };

    config = lib.mkIf config.steamShortcuts.enable {
      home.packages = [steam-shortcuts];

      systemd.user.services.steam-shortcuts = {
        Unit.Description = "Create launcher entries for installed Steam games";
        Service = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${lib.getExe steam-shortcuts}";
          ExecStop = "${lib.getExe steam-shortcuts} clean";
        };
        Install.WantedBy = ["default.target"];
      };

      systemd.user.services.steam-shortcuts-refresh = {
        Unit = {
          Description = "Refresh launcher entries for installed Steam games";
          StartLimitIntervalSec = 0;
        };
        Service = {
          Type = "oneshot";
          ExecStart = "${lib.getExe steam-shortcuts}";
        };
      };
      systemd.user.paths.steam-shortcuts-refresh = {
        Unit.Description = "Watch the Steam library for installed games";
        Path.PathModified = "${steamRoot}/steamapps/libraryfolders.vdf";
        Install.WantedBy = ["default.target"];
      };
    };
  };
}
