{
  description = "Entenwilli's NixOS config";

  nixConfig = {
    abort-on-warn = true;
    allow-import-from-derivation = false;
  };

  inputs = {
    # Nixpkgs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    # Home manager
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # NUR
    nur.url = "github:nix-community/nur";
    nur.inputs.nixpkgs.follows = "nixpkgs";

    # Impermanence
    impermanence.url = "github:nix-community/impermanence";

    # Hardware configuration
    hardware.url = "github:nixos/nixos-hardware";

    # Flake utils
    flake-utils.url = "github:numtide/flake-utils";

    # Credential management wth sops
    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    # Neovim Configuration
    entenvim.url = "github:Entenwilli/neovim/nixvim";
    entenvim.inputs.nixpkgs.follows = "nixpkgs";

    # Disk partitioning
    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    # Secure Boot
    lanzaboote.url = "github:nix-community/lanzaboote/v1.2.0";
    lanzaboote.inputs.nixpkgs.follows = "nixpkgs";

    # Remote installation tooling
    nixos-anywhere.url = "github:nix-community/nixos-anywhere";
    nixos-anywhere.inputs.nixpkgs.follows = "nixpkgs";

    # Mail server
    nixos-mailserver.url = "gitlab:simple-nixos-mailserver/nixos-mailserver/nixos-26.11";
    nixos-mailserver.inputs.nixpkgs.follows = "nixpkgs";

    # Minecraft servers
    nix-minecraft.url = "github:Infinidoge/nix-minecraft";

    # Quickshell
    entenshell.url = "git+ssh://git@github.com/Entenwilli/shell";
    entenshell.inputs.nixpkgs.follows = "nixpkgs";

    entenshell-cli.url = "git+ssh://git@github.com/Entenwilli/Entenshell-CLI";
    entenshell-cli.inputs.nixpkgs.follows = "nixpkgs";

    # Macro Tracker
    macro-tracker.url = "git+ssh://git@github.com/Entenwilli/MacroTracker";
    macro-tracker.inputs.nixpkgs.follows = "nixpkgs";

    # Color theming
    base16.url = "github:SenchoPens/base16.nix";
    color-schemes.url = "github:tinted-theming/schemes";
    color-schemes.flake = false;

    # Zen Browser
    zen-browser.url = "github:0xc000022070/zen-browser-flake";
    zen-browser.inputs.nixpkgs.follows = "nixpkgs-unstable";
    zen-browser.inputs.home-manager.follows = "home-manager";

    # Helium Browser
    helium-browser.url = "github:oxcl/nix-flake-helium-browser";
    helium-browser.inputs.nixpkgs.follows = "nixpkgs";

    # Hyprpaper flake
    hyprpaper.url = "github:hyprwm/Hyprpaper";

    # Hyprshutdown flake
    hyprshutdown.url = "github:hyprwm/hyprshutdown";

    # Spicetify
    spicetify-nix.url = "github:Gerg-L/spicetify-nix";
    spicetify-nix.inputs.nixpkgs.follows = "nixpkgs";

    csp.url = "github:h-banii/clip-studio-paint-nix";

    # Flake Parts
    flake-parts.url = "github:hercules-ci/flake-parts";

    # Import Tree
    import-tree.url = "github:vic/import-tree";
  };

  outputs = inputs: let
    inherit (inputs.nixpkgs) lib;
    inherit (lib.fileset) toList fileFilter;
    isNixModule = file: file.hasExt "nix" && !lib.hasPrefix "_" file.name;
    importTree = path: toList (fileFilter isNixModule path);
    mkFlake = inputs.flake-parts.lib.mkFlake {inherit inputs;};
  in
    mkFlake {
      imports = importTree ./modules;
      systems = [
        "x86_64-linux"
      ];
    };
}
