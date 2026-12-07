{...}: {
  flake.nixosModules.desktop-hardware = {
    lib,
    pkgs,
    config,
    ...
  }: {
    boot = {
      extraModulePackages = with config.boot.kernelPackages; [
        v4l2loopback.out
      ];
      extraModprobeConfig = ''
        options v4l2loopback devices=2 exclusive_caps=1
      '';
    };

    services.xserver.videoDrivers = ["amdgpu"];

    hardware.amdgpu = {
      initrd.enable = true;
    };

    hardware.graphics = {
      enable = true;
      package = pkgs.mesa;
      enable32Bit = true;
    };

    boot.initrd.availableKernelModules = ["xhci_pci" "ahci" "nvme" "usbhid" "usb_storage" "sd_mod"];
    boot.kernelParams = ["split_lock_detect=off"];
    boot.kernelModules = ["kvm-amd" "ntsync" "v4l2loopback"];
    boot.kernelPackages = pkgs.linuxPackagesFor pkgs.linux_zen;

    fileSystems."/steam-library" = {
      device = "/dev/disk/by-uuid/def7cbb4-3114-48ad-8060-d28fd5046e1a";
      fsType = "btrfs";
    };
    fileSystems."/media" = {
      device = "/dev/disk/by-uuid/e25d4296-b173-479b-8e48-78fa4d5837fc";
      fsType = "btrfs";
    };

    # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
    # (the default) this is the recommended approach. When using systemd-networkd it's
    # still possible to use this option, but it's recommended to use it in conjunction
    # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
    networking.useDHCP = lib.mkDefault true;
    # networking.interfaces.enp7s0.useDHCP = lib.mkDefault true;
    # networking.interfaces.wlp8s0.useDHCP = lib.mkDefault true;
    networking.networkmanager.wifi.powersave = lib.mkForce false;

    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
    hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
  };
}
