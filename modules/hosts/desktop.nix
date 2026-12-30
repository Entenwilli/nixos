{
  inputs,
  self,
  ...
}: {
  flake.nixosConfigurations.nixos-desktop = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      inputs.impermanence.nixosModules.impermanence
      inputs.base16.nixosModule
      {
        scheme = "${inputs.color-schemes}/base24/catppuccin-mocha.yaml";
      }
      inputs.sops-nix.nixosModules.sops
      self.nixosModules.desktop
      self.nixosModules.desktop-home-manager
    ];
  };

  flake.nixosModules.desktop = {
    pkgs,
    config,
    lib,
    ...
  }: let
    mkSpecialisationScripts = name: [
      (pkgs.writeShellScriptBin "switch-to-${name}" ''
        set -euo pipefail
        if [ "$(cat /etc/specialisation 2>/dev/null || true)" = "${name}" ]; then
          echo "Already in specialisation '${name}'."
          exit 0
        fi
        exec /run/wrappers/bin/sudo /nix/var/nix/profiles/system/specialisation/${name}/bin/switch-to-configuration test
      '')
      (pkgs.writeShellScriptBin "switch-from-${name}" ''
        set -euo pipefail
        if [ "$(cat /etc/specialisation 2>/dev/null || true)" != "${name}" ]; then
          echo "Not in specialisation '${name}'."
          exit 0
        fi
        exec /run/wrappers/bin/sudo /nix/var/nix/profiles/system/bin/switch-to-configuration test
      '')
    ];
  in {
    imports = [
      self.nixosModules.desktop-hardware
      self.nixosModules.desktop-storage
      self.nixosModules.secure-boot
      self.nixosModules.common
      self.nixosModules.llama
    ];

    specialisation.focused = {
      configuration = {
        imports = [
          self.nixosModules.desktop-focused
        ];
      };
    };

    # Boot into focused mode by default (newest generation of the focused specialisation)
    boot.lanzaboote.settings.default = "nixos-generation-*-specialisation-focused-*";

    specialisation.freetime = {
      configuration = {
        imports = [
          self.nixosModules.desktop-freetime
        ];
      };
    };

    # Desktop packages only
    environment.systemPackages = with pkgs;
      [
        btop-rocm
        via
      ]
      ++ lib.optionals (!config.focusedMode.enable) [
        scrcpy
        android-tools
        wonderdraft
      ]
      ++ lib.concatMap mkSpecialisationScripts ["focused" "freetime"];

    hostRole = "desktop";

    llama.enable = true;

    # Enable impermanence
    impermanence.enable = true;

    # Enable virtualization
    virtualization.enable = true;

    # Enable secure boot
    secureBoot.enable = true;

    # Setup syncthing
    syncthing.enable = true;
    sops.secrets."syncthing-desktop-key" = {
      restartUnits = ["syncthing.service"];
    };
    syncthing.keySecretName = "syncthing-desktop-key";
    sops.secrets."syncthing-desktop-cert" = {
      restartUnits = ["syncthing.service"];
    };
    syncthing.certSecretName = "syncthing-desktop-cert";
    sops.secrets."syncthing-desktop-gui-password" = {
      owner = config.syncthing.user;
      restartUnits = ["syncthing-init.service"];
    };
    syncthing.guiPasswordFile = config.sops.secrets."syncthing-desktop-gui-password".path;

    # Set Hostname
    networking.hostName = "nixos-desktop";

    # This option defines the first version of NixOS you have installed on this particular machine,
    # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
    #
    # Most users should NEVER change this value after the initial install, for any reason,
    # even if you've upgraded your system to a new NixOS release.
    #
    # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
    # so changing it will NOT upgrade your system.
    #
    # This value being lower than the current NixOS release does NOT mean your system is
    # out of date, out of support, or vulnerable.
    #
    # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
    # and migrated your data accordingly.
    #
    # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
    system.stateVersion = "25.05"; # Did you read the comment?
  };
  flake.nixosModules.desktop-focused = {...}: {
    system.nixos.tags = ["focused"];

    environment.etc."specialisation".text = "focused";

    focusedMode.enable = true;

    home-manager.users.felix.focusedMode.enable = true;
  };
  flake.nixosModules.desktop-freetime = {
    pkgs,
    config,
    lib,
    ...
  }: {
    system.nixos.tags = ["freetime"];

    environment.etc."specialisation".text = "freetime";

    gaming.enable = true;

    home-manager.users.felix.steamShortcuts.enable = true;
  };
}
