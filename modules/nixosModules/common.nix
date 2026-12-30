{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.common = {
    pkgs,
    config,
    lib,
    ...
  }: {
    imports = [
      self.nixosModules.bluetooth
      self.nixosModules.borgbackup
      self.nixosModules.drawing
      self.nixosModules.focused-mode
      self.nixosModules.gaming
      self.nixosModules.host-role
      self.nixosModules.hyprland
      self.nixosModules.i18n
      self.nixosModules.impermanence
      self.nixosModules.kobodl
      self.nixosModules.laptop-additions
      self.nixosModules.lnxlink
      self.nixosModules.network
      self.nixosModules.niri
      self.nixosModules.nix
      self.nixosModules.nixos-helper
      self.nixosModules.notifications
      self.nixosModules.obs
      self.nixosModules.openrgb
      self.nixosModules.openssh
      # FIXME: ROCm GPU acceleration makes the build very slow
      #self.nixosModules.rocm
      self.nixosModules.secrets
      self.nixosModules.shell
      self.nixosModules.streamcontroller
      self.nixosModules.syncthing
      self.nixosModules.virtualization
    ];

    # Configure nix package manager
    nixpkgs = {
      overlays = [
        self.overlays.additions
        self.overlays.modifications
        self.overlays.unstable-packages
        self.overlays.chromium-flags
        inputs.nur.overlays.default
      ];
      config = {
        allowUnfree = true;
        permittedInsecurePackages = [
          "electron-41.10.7"
          "firefox-esr-140-bin-unwrapped-140.17.0esr"
        ];
      };
    };

    i18n.enable = true;

    security.polkit.enable = true;
    security.polkit.enablePkexecWrapper = true;

    system.userActivationScripts.restart-hyprpolkitagent.text = ''
      if ${pkgs.systemd}/bin/systemctl --user is-active --quiet graphical-session.target; then
        ${pkgs.systemd}/bin/systemctl --user restart hyprpolkitagent.service || true
      fi
    '';

    # This will add each flake input as a registry
    # To make nix3 commands consistent with your flake
    nix.registry = (lib.mapAttrs (_: flake: {inherit flake;})) ((lib.filterAttrs (_: lib.isType "flake")) inputs);

    # This will additionally add your inputs to the system's legacy channels
    # Making legacy nix commands consistent as well, awesome!
    nix.nixPath = ["/etc/nix/path"];
    environment.etc =
      lib.mapAttrs'
      (name: value: {
        name = "nix/path/${name}";
        value.source = value.flake;
      })
      config.nix.registry;

    # NixOS Configuration
    nix.settings = {
      # Enable flakes and new 'nix' command
      experimental-features = ["nix-command" "flakes"];
      # Deduplicate and optimize nix store
      auto-optimise-store = true;

      # Sane Nix defaults
      allow-import-from-derivation = false;
      abort-on-warn = true;

      # Download speed enhancement
      http-connections = 128;
      max-substitution-jobs = 128;
      max-jobs = "auto";
    };

    nix.daemonCPUSchedPolicy = "batch";
    nix.daemonIOSchedClass = "best-effort";
    nix.daemonIOSchedPriority = 7;

    # Flake caching
    nix.settings = {
      substituters = [
        "https://binarycache.fschwickerath.de"
        "https://hyprland.cachix.org"
      ];
      trusted-public-keys = [
        "binarycache.fschwickerath.de:485gFIlZC//bI79ITfHsCQqlCDaRlQI7HPaxDKhI7TM="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      ];
    };

    # Enable nixos-helper
    nixos-helper.enable = true;

    services.udisks2.enable = true;
    services.gvfs.enable = true;

    programs.java = {
      enable = true;
      package = pkgs.javaPackages.compiler.openjdk21;
    };

    programs.ausweisapp = {
      enable = true;
      openFirewall = true;
    };

    programs.ssh.enableAskPassword = true;
    programs.ssh.askPassword = "${pkgs.seahorse}/libexec/seahorse/ssh-askpass";

    services.dbus = {
      enable = true;
    };

    # Boot splash screen
    boot.consoleLogLevel = 0;
    boot.kernelParams = ["quiet" "systemd.show_status=auto" "rd.udev.log_level=0"];
    boot.plymouth = {
      enable = true;
      themePackages = with pkgs; [
        (catppuccin-plymouth.override {
          variant = "mocha";
        })
      ];
      logo = "${pkgs.nixos-icons}/share/icons/hicolor/128x128/apps/nix-snowflake-white.png";
      theme = "catppuccin-mocha";
    };

    # Enable display manager
    services.xserver.enable = true;
    services.displayManager = {
      sddm = {
        enable = true;
        wayland.enable = true;
        settings = {
          Autologin = {
            Session = "niri.desktop";
            User = "felix";
          };
        };
      };
    };

    security.pam.loginLimits = [
      {
        domain = "*";
        type = "-";
        item = "nofile";
        value = "524288";
      }
    ];

    environment.sessionVariables = {
      EDITOR = "nvim";
    };

    programs.direnv = {
      enable = true;
      enableFishIntegration = true;
      loadInNixShell = true;
    };

    # Set your time zone.
    time.timeZone = "Europe/Berlin";

    # Enable fish
    programs.fish.enable = true;
    users.defaultUserShell = pkgs.fish;
    documentation.man.cache.enable = true;

    # Define a user account. Don't forget to set a password with ‘passwd’.
    users.users.felix = {
      hashedPassword = "$y$j9T$hHy3Jnr8hvdSqLRV3z2760$G.Hr/DOnqhA6c2IfcAcPDGByVm8EOrtvKTnrGKYPodB";
      uid = 1000;
      isNormalUser = true;
      shell = pkgs.fish;
      extraGroups = ["wheel" "audio" "network" "networkmanager" "video" "render" "docker" "gamemode"]; # Enable ‘sudo’ for the user.
      packages = with pkgs; [
        eza
        libva
        ffmpeg
      ];
    };

    # List packages installed in system profile. To search, run:
    # $ nix search wget
    environment.systemPackages = with pkgs;
      [
        gnome-network-displays
        vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
        wget
        age
        sops
        git
        fastfetch
        nodejs
        gcc
        prettierd
        playerctl
        pamixer
        pulseaudio
        binutils
        libarchive
        man-pages
        glibcInfo
        eclipse-dfa
        adwaita-icon-theme
        shared-mime-info
        xdg-user-dirs
        goldendict-ng
        hunspell
        solidtime-desktop
        lnxlink
        hyprland-preview-share-picker
        mecab
        inputs.entenvim.packages.${pkgs.stdenv.hostPlatform.system}.default
        keepassxc
      ]
      ++ lib.optionals (!config.focusedMode.enable) [
        element-desktop
        qbittorrent
        claude-desktop
      ];

    # Create Data Flow Analysis symlink
    system.activationScripts = {
      eclipse-dfa.text = "ln -sfn ${pkgs.eclipse-dfa}/DataFlowAnalysisBench/plugins-normalized /etc/eclipse-dfa";
    };

    # Ports for gnome-network-displays
    networking.firewall.allowedTCPPorts = [7236 7250];
    networking.firewall.allowedUDPPorts = [7236 5353];
    services.avahi.enable = true;

    # Setup audio
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      wireplumber.enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
    services.pipewire.extraConfig.pipewire."10-clock-rate" = {
      "context.properties" = {
        "default.clock.rate" = 48000;
      };
    };

    services.pipewire.extraConfig.pipewire."92-low-latency" = {
      "context.properties" = {
        "default.clock.rate" = 48000;
        "default.clock.quantum" = 256;
        "default.clock.min-quantum" = 256;
        "default.clock.max-quantum" = 256;
      };
    };

    # Installing Fonts
    fonts.packages = with pkgs; [
      nerd-fonts.fira-code
      nerd-fonts.hack
      nerd-fonts.jetbrains-mono
      jetbrains-mono
      ipafont
      ipaexfont
    ];

    # Configure bluetooth

    programs.ssh = {
      startAgent = true;
    };

    # Japanese IMEs
    i18n.inputMethod = {
      type = "fcitx5";
      enable = true;
      fcitx5 = {
        waylandFrontend = true;
        addons = with pkgs; [
          fcitx5-gtk
          fcitx5-mozc
          catppuccin-fcitx5
        ];
      };
    };

    programs.gnupg = {
      agent.enable = true;
      agent.pinentryPackage = pkgs.pinentry-rofi;
    };

    hardware.enableRedistributableFirmware = true;

    boot.kernel.sysctl = {
      "kernel.perf_event_paranoid" = 1;
      "kernel.kptr_restrict" = 0;
    };
  };
}
