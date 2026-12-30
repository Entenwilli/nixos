{
  inputs,
  self,
  ...
}: {
  flake.nixosConfigurations.nixos-box = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {inherit inputs;};
    modules = [
      inputs.disko.nixosModules.disko
      inputs.sops-nix.nixosModules.sops
      self.nixosModules.box
    ];
  };

  flake.nixosModules.box = {
    config,
    pkgs,
    ...
  }: {
    imports = [
      self.nixosModules.box-hardware
      self.nixosModules.box-disk
      self.nixosModules.box-network
      self.nixosModules.box-zone
      self.nixosModules.openssh
      self.nixosModules.traefik
      self.nixosModules.borgbackup
      self.nixosModules.dns
      self.nixosModules.mailserver
      self.nixosModules.radicale
    ];

    traefik.enable = true;
    mail.enable = true;
    radicale.enable = true;

    dns = {
      enable = true;
      listen = [
        "185.194.142.93@53"
        "2a03:4000:1c:7b3:5816:77ff:fef2:aa78@53"
        "127.0.0.1@5353"
      ];
    };

    borgbackup = {
      enable = true;
      repoName = "Box";
      ntfyUrl = "https://notifications.fschwickerath.de";
      successPushUrlFile = config.sops.secrets."uptime-kuma-borg-push-url".path;
    };

    sops.secrets."borg-passphrase".path = "/root/borg";
    sops.secrets."borg-ssh-key".path = "/root/id_backup";
    sops.secrets."uptime-kuma-borg-push-url" = {};

    sops.defaultSopsFile = ../../secrets/nixos-box.yaml;
    sops.defaultSopsFormat = "yaml";
    sops.age.sshKeyPaths = [];
    sops.age.keyFile = "/var/lib/sops-nix/key.txt";

    nix.settings = {
      experimental-features = ["nix-command" "flakes"];
      auto-optimise-store = true;
    };

    users.users.root.openssh.authorizedKeys.keys = ["ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE3jshF9A5qT7efeZBHTzRwWQULeIQBPdgOgh1pbFd0k felix@fschwickerath.de"];

    environment.systemPackages = with pkgs; [
      git
      neovim
      knot-dns
    ];

    networking.firewall.allowedTCPPorts = [22 80 443];
    time.timeZone = "Europe/Berlin";

    system.autoUpgrade = {
      enable = true;
      flake = "github:Entenwilli/nixos#nixos-box";
      dates = "03:45";
      allowReboot = false;
    };

    programs.nh = {
      enable = true;
      clean.enable = true;
    };

    system.stateVersion = "26.11";
  };
}
