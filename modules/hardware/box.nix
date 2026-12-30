{...}: {
  flake.nixosModules.box-hardware = {
    lib,
    modulesPath,
    ...
  }: {
    imports = [
      (modulesPath + "/profiles/qemu-guest.nix")
    ];

    boot.initrd.availableKernelModules = ["ata_piix" "uhci_hcd" "sr_mod"];

    services.qemuGuest.enable = true;

    swapDevices = [
      {
        device = "/swap/swapfile";
        size = 2 * 1024;
      }
    ];

    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  };
}
