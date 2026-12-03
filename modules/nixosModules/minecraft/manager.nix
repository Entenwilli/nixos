{...}: {
  flake.nixosModules.minecraft-manager = {
    config,
    pkgs,
    lib,
    ...
  }: let
    cfg = config.minecraft.manager;
    mc = config.services.minecraft-servers;

    serverUnit = "minecraft-server-${cfg.server}.service";
    updateUnit = "minecraft-update.service";
    systemctl = "${pkgs.systemd}/bin/systemctl";

    privileged = {
      start = "${systemctl} start ${serverUnit}";
      stop = "${systemctl} stop ${serverUnit}";
      restart = "${systemctl} restart ${serverUnit}";
      update = "${systemctl} start ${updateUnit}";
    };

    sftpServer = config.services.openssh.sftpServerExecutable;

    gate = pkgs.writeShellApplication {
      name = "minecraft-manager-gate";
      runtimeInputs = [pkgs.coreutils];
      text = ''
        cmd="''${SSH_ORIGINAL_COMMAND:-}"

        usage() {
          cat >&2 <<'EOF'
        Allowed commands:
          start     start the Minecraft server
          stop      stop the Minecraft server
          restart   restart the Minecraft server
          status    show the server status
          update    pull the latest server configuration, apply it and restart the server
                    (takes several minutes; safe to disconnect, it keeps running)
        File access: use SFTP (sftp, scp, sshfs, FileZilla, WinSCP, ...).
        EOF
        }

        case "$cmd" in
          internal-sftp* | "${sftpServer}"*)
            exec "${sftpServer}" -d "${mc.dataDir}/${cfg.server}" -u 0007 -P symlink,hardlink
            ;;
          start)
            exec /run/wrappers/bin/sudo -n ${systemctl} start ${serverUnit}
            ;;
          stop)
            exec /run/wrappers/bin/sudo -n ${systemctl} stop ${serverUnit}
            ;;
          restart)
            exec /run/wrappers/bin/sudo -n ${systemctl} restart ${serverUnit}
            ;;
          update)
            echo "Updating configuration and restarting the server, this can take a while..." >&2
            exec /run/wrappers/bin/sudo -n ${systemctl} start ${updateUnit}
            ;;
          status)
            exec ${systemctl} status --no-pager --lines=0 ${serverUnit}
            ;;
          *)
            usage
            exit 1
            ;;
        esac
      '';
    };
  in {
    options.minecraft.manager = {
      enable = lib.mkEnableOption "a restricted SSH account to manage the Minecraft server";

      user = lib.mkOption {
        type = lib.types.str;
        default = "mcadmin";
        description = "Name of the manager account.";
      };

      server = lib.mkOption {
        type = lib.types.str;
        default = "fabric";
        description = "Name of the nix-minecraft server (services.minecraft-servers.servers.<name>) to manage.";
      };

      authorizedKeys = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        description = "SSH public keys of the manager. `restrict` is prepended automatically.";
      };
    };

    config = lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = config.minecraft.enable && mc.servers ? ${cfg.server};
          message = "minecraft.manager: server '${cfg.server}' is not configured.";
        }
        {
          assertion = config.system.autoUpgrade.enable && config.system.autoUpgrade.flake != null;
          message = "minecraft.manager: the update command reuses nixos-upgrade.service; enable system.autoUpgrade with a flake.";
        }
      ];

      users.users.${cfg.user} = {
        isNormalUser = true;
        description = "Minecraft server manager (restricted)";
        group = mc.group;
        home = "/var/empty";
        createHome = false;
        shell = pkgs.bashInteractive;
        extraGroups = [];
        openssh.authorizedKeys.keys = map (k: "restrict ${k}") cfg.authorizedKeys;
      };

      security.sudo.extraRules = [
        {
          users = [cfg.user];
          commands =
            map (command: {
              inherit command;
              options = ["NOPASSWD"];
            })
            (lib.attrValues privileged);
        }
      ];

      services.openssh.extraConfig = ''
        Match User ${cfg.user}
          AuthenticationMethods publickey
          ForceCommand ${lib.getExe gate}
          PermitTTY no
          PermitUserRC no
          PermitTunnel no
          DisableForwarding yes
        Match all
      '';

      systemd.services.minecraft-update = {
        description = "Update system configuration and restart Minecraft server '${cfg.server}'";
        restartIfChanged = false;
        stopIfChanged = false;
        serviceConfig.Type = "oneshot";
        script = ''
          ${systemctl} start nixos-upgrade.service
          ${systemctl} restart ${serverUnit}
        '';
      };
    };
  };
}
