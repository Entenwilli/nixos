{...}: {
  flake.nixosModules.desktop-storage = {pkgs, ...}: let
    cryptDevice = "/dev/mapper/cryptsystem";
    btrfsOpts = ["compress=zstd" "noatime"];
  in {
    boot.loader = {
      efi.canTouchEfiVariables = true;
      efi.efiSysMountPoint = "/boot";
      systemd-boot = {
        enable = true;
        configurationLimit = 10;
      };
    };

    boot.initrd.luks.devices.cryptsystem = {
      device = "/dev/disk/by-partlabel/system-crypt";
      allowDiscards = true;
      bypassWorkqueues = true;
      crypttabExtraOpts = ["tpm2-device=auto"];
    };

    environment.etc.crypttab.text = ''
      games /dev/disk/by-partlabel/games-crypt /persistent/etc/luks-keys/games.key luks,discard,nofail
    '';

    boot.initrd.systemd = {
      initrdBin = with pkgs; [
        btrfs-progs
        coreutils
        util-linux
        findutils
      ];

      services.prune-subvolumes = {
        requiredBy = ["initrd.target"];
        before = ["sysroot.mount"];
        requires = ["dev-mapper-cryptsystem.device"];
        after = [
          "dev-mapper-cryptsystem.device"
          "initrd-root-device.target"
          "local-fs-pre.target"
        ];
        unitConfig.DefaultDependencies = false;
        serviceConfig = {
          Type = "oneshot";
          StandardOutput = "journal+console";
          StandardError = "journal+console";
        };
        script = ''
          mkdir /btrfs_tmp
          mount -t btrfs -o subvolid=5 ${cryptDevice} /btrfs_tmp

          delete_subvolume_recursively() {
              IFS=$'\n'
              for i in $(btrfs subvolume list -o "$1" | cut -f 9- -d ' '); do
                  delete_subvolume_recursively "/btrfs_tmp/$i"
              done
              btrfs subvolume delete "$1"
          }

          rotate() {
              if [[ -e "/btrfs_tmp/$1" ]]; then
                  mkdir -p "/btrfs_tmp/$2"
                  timestamp=$(date --date="@$(stat -c %Y "/btrfs_tmp/$1")" "+%Y-%m-%-d_%H:%M:%S")
                  mv "/btrfs_tmp/$1" "/btrfs_tmp/$2/$timestamp"
              fi

              for i in $(find "/btrfs_tmp/$2/" -mindepth 1 -maxdepth 1 -mtime +7); do
                  delete_subvolume_recursively "$i"
              done

              btrfs subvolume create "/btrfs_tmp/$1"
          }

          rotate root old_roots
          rotate home old_homes
          chown 1000:100 /btrfs_tmp/home

          umount /btrfs_tmp
        '';
      };
    };

    fileSystems."/" = {
      device = cryptDevice;
      fsType = "btrfs";
      options = ["subvol=root"] ++ btrfsOpts;
    };

    fileSystems."/persistent" = {
      device = cryptDevice;
      fsType = "btrfs";
      neededForBoot = true;
      options = ["subvol=persistent"] ++ btrfsOpts;
    };

    fileSystems."/nix" = {
      device = cryptDevice;
      fsType = "btrfs";
      neededForBoot = true;
      options = ["subvol=nix"] ++ btrfsOpts;
    };

    fileSystems."/home/felix" = {
      device = cryptDevice;
      fsType = "btrfs";
      neededForBoot = true;
      options = ["subvol=home"] ++ btrfsOpts;
    };

    fileSystems."/swap" = {
      device = cryptDevice;
      fsType = "btrfs";
      options = ["subvol=swap" "noatime"];
    };

    fileSystems."/boot" = {
      device = "/dev/disk/by-partlabel/system-esp";
      fsType = "vfat";
      options = ["fmask=0077" "dmask=0077"];
    };

    fileSystems."/steam-library" = {
      device = cryptDevice;
      fsType = "btrfs";
      options = ["subvol=steam"] ++ btrfsOpts;
    };

    fileSystems."/games" = {
      device = "/dev/mapper/games";
      fsType = "btrfs";
      options = ["compress=zstd" "noatime" "nofail"];
    };

    swapDevices = [{device = "/swap/swapfile";}];

    zramSwap = {
      enable = true;
      memoryPercent = 50;
      priority = 100;
    };

    boot.kernel.sysctl = {
      "vm.swappiness" = 180;
      "vm.page-cluster" = 0;
    };
  };
}
