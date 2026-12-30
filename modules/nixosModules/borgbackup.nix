{...}: {
  flake.nixosModules.borgbackup = {
    config,
    pkgs,
    lib,
    ...
  }: {
    options.borgbackup.enable = lib.mkEnableOption "Enable borgbackup";

    options.borgbackup.sourcePaths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = ''
        Live filesystem paths to include in the borg backup. Paths are
        automatically remapped onto the read-only pre-backup btrfs snapshot,
        so services do not need to be stopped for a consistent backup.
      '';
    };

    options.borgbackup.repoName = lib.mkOption {
      type = lib.types.str;
      default = "NixOSServer";
      description = "Name of the borg repository below backups/ on the storage box.";
    };

    options.borgbackup.ntfyUrl = lib.mkOption {
      type = lib.types.str;
      default = "http://127.0.0.1:28982";
      description = "Base URL of the ntfy server that receives backup failure alerts.";
    };

    options.borgbackup.successPushUrlFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "File containing a URL that is requested after every successful backup, e.g. an Uptime Kuma push monitor.";
    };

    config = lib.mkIf config.borgbackup.enable {
      borgbackup.sourcePaths = ["/root"] ++ lib.optional (config.users.users ? felix) "/home/felix/";

      systemd.tmpfiles.rules = ["d /.snapshots 0700 root root -"];

      programs.ssh.knownHosts.hetzner-storagebox = {
        hostNames = ["[u543537.your-storagebox.de]:23"];
        publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIICf9svRenC/PLKIL9nk6K/pxQgoiFC41wTNvoIncOxs";
      };

      sops.secrets."ntfy-borg-alerts-env" = {};

      systemd.services.borgbackup-job-backup = {
        onFailure = ["borgbackup-notify-failure.service"];
        serviceConfig.ExecStartPost = lib.mkIf (config.borgbackup.successPushUrlFile != null) [
          (pkgs.writeShellScript "borgbackup-push-success" ''
            ${pkgs.curl}/bin/curl -fsS --retry 3 --max-time 30 -o /dev/null "$(cat ${config.borgbackup.successPushUrlFile})"
          '')
        ];
      };
      systemd.services.borgbackup-notify-failure = {
        description = "Notify via ntfy about failed borg backup";
        serviceConfig = {
          Type = "oneshot";
          EnvironmentFile = config.sops.secrets."ntfy-borg-alerts-env".path;
        };
        script = ''
          ${pkgs.systemd}/bin/journalctl -u borgbackup-job-backup.service \
            --invocation=0 -n 10 --no-pager -o cat \
            | ${pkgs.curl}/bin/curl -fsS --retry 3 \
              -H "Authorization: Bearer $NTFY_TOKEN" \
              -H "Title: Borg backup failed on ${config.networking.hostName}" \
              -H "Priority: high" \
              -H "Tags: warning,floppy_disk" \
              --data-binary @- \
              ${config.borgbackup.ntfyUrl}/server-backups
        '';
      };

      services.borgbackup.jobs.backup = {
        doInit = true;
        repo = "ssh://u543537@u543537.your-storagebox.de:23/./backups/${config.borgbackup.repoName}";
        environment = {
          BORG_RSH = "ssh -i /root/id_backup";
        };
        encryption = {
          mode = "repokey-blake2";
          passCommand = "cat /root/borg";
        };
        compression = "auto,lzma";
        startAt = "*-*-* 05:00:00";
        prune.keep = {
          within = "1d";
          daily = 7;
          monthly = -1;
        };
        readWritePaths = ["/.snapshots"];
        paths = map (p: "/.snapshots/borg-pre" + p) config.borgbackup.sourcePaths;
        extraArgs = ["--debug" "--verbose"];
        preHook = ''
          if [ -d /.snapshots/borg-pre ]; then
            ${pkgs.btrfs-progs}/bin/btrfs subvolume delete /.snapshots/borg-pre
          fi
          ${pkgs.btrfs-progs}/bin/btrfs subvolume snapshot -r / /.snapshots/borg-pre
        '';
        postHook = ''
          if [ -d /.snapshots/borg-pre ]; then
            ${pkgs.btrfs-progs}/bin/btrfs subvolume delete /.snapshots/borg-pre
          fi
        '';
      };
    };
  };
}
