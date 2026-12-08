{...}: {
  flake.homeManagerModules.ntfy-client = {
    pkgs,
    config,
    lib,
    ...
  }: let
    cfg = config.ntfy-client;

    notify = pkgs.writeShellScript "ntfy-desktop-notify" ''
      case "''${NTFY_PRIORITY:-3}" in
        1|2) urgency=low ;;
        4|5) urgency=critical ;;
        *) urgency=normal ;;
      esac
      exec ${pkgs.libnotify}/bin/notify-send \
        --app-name=ntfy \
        --urgency="$urgency" \
        "''${NTFY_TITLE:-$NTFY_TOPIC}" \
        "$NTFY_MESSAGE"
    '';

    clientConfig = {
      default-host = cfg.host;
      subscribe =
        map (topic: {
          inherit topic;
          command = "${notify}";
        })
        cfg.topics;
    };

    configFile =
      if cfg.tokenSecret == null
      then pkgs.writeText "ntfy-client.yml" (builtins.toJSON clientConfig)
      else config.sops.templates."ntfy-client.yml".path;
  in {
    options.ntfy-client = {
      enable = lib.mkEnableOption "desktop notifications from the ntfy server";

      host = lib.mkOption {
        type = lib.types.str;
        default = "https://notifications.fschwickerath.de";
        description = "ntfy server to subscribe to.";
      };

      topics = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = ["server-backups" "grafana-alerts"];
        description = "Topics to show as desktop notifications.";
      };

      tokenSecret = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "ntfy-client-token";
        description = ''
          Name of a sops secret (in the home-manager sops file) containing a
          bare ntfy access token (tk_...). Needed if the topics are not
          readable anonymously.
        '';
      };
    };

    config = lib.mkIf cfg.enable (lib.mkMerge [
      {
        home.packages = [pkgs.ntfy-sh];

        systemd.user.services.ntfy-client = {
          Unit = {
            Description = "ntfy desktop notification subscriber";
            After = ["graphical-session.target" "network-online.target"];
            PartOf = ["graphical-session.target"];
          };
          Service = {
            ExecStart = "${pkgs.ntfy-sh}/bin/ntfy subscribe --config ${configFile} --from-config";
            Restart = "always";
            RestartSec = 10;
          };
          Install.WantedBy = ["graphical-session.target"];
        };
      }

      (lib.mkIf (cfg.tokenSecret != null) {
        sops.secrets.${cfg.tokenSecret} = {};
        sops.templates."ntfy-client.yml".content =
          builtins.toJSON (clientConfig
            // {default-token = config.sops.placeholder.${cfg.tokenSecret};});
        systemd.user.services.ntfy-client.Unit.After = ["sops-nix.service"];
      })
    ]);
  };
}
