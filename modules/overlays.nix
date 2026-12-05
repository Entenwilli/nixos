{
  inputs,
  lib,
  ...
}: let
  overlays = {
    additions = final: prev:
      import ../pkgs {
        pkgs = final;
        inherit prev;
      }
      // {
        entenshell = inputs.entenshell.packages.${final.stdenv.hostPlatform.system}.entenshell;
      };

    modifications = final: prev: {
      gnome-network-displays-patched = prev.gnome-network-displays.overrideAttrs (old: {
        nativeBuildInputs = old.nativeBuildInputs ++ [prev.gtk3 prev.wpa_supplicant prev.glib-networking prev.gst_all_1.gstreamer prev.gst_all_1.gst-plugins-base prev.gst_all_1.gst-vaapi];
      });

      mecab = prev.mecab.overrideAttrs (_: {
        postInstall = ''
          mkdir -p $out/lib/mecab/dic
          ln -s ${prev.mecab-ipadic-neologd} $out/lib/mecab/dic/ipadic
        '';
      });

      streamcontroller = prev.streamcontroller.overrideAttrs (_old: {
        version = "1.5.0-beta.16";
        src = final.fetchFromGitHub {
          owner = "StreamController";
          repo = "StreamController";
          rev = "745b4940ecdd35adbfedecac62ce1609f09c3dfd";
          hash = "sha256-59ICaBt2v06AdcZQET8bFa4a9HCkhU1ubDzGXIwi8YQ=";
        };
      });
    };

    chromium-flags = final: prev: let
      flags = lib.concatStringsSep " " final.chromiumFlags;
      withFlags = pkg: pkg.override {commandLineArgs = flags;};
      wrapWithFlags = pkg: bin:
        final.symlinkJoin {
          inherit (pkg) name meta;
          paths = [pkg];
          nativeBuildInputs = [final.makeWrapper];
          postBuild = ''
            wrapProgram $out/bin/${bin} --add-flags ${lib.escapeShellArg flags}
          '';
        };
    in {
      chromiumFlags = [
        "--password-store=gnome-libsecret"
      ];

      claude-desktop = withFlags prev.claude-desktop;
      obsidian = withFlags prev.obsidian;
      element-desktop = wrapWithFlags prev.element-desktop "element-desktop";
      solidtime-desktop = wrapWithFlags prev.solidtime-desktop "solidtime-desktop";

      unstable =
        prev.unstable
        // {
          vesktop = wrapWithFlags prev.unstable.vesktop "vesktop";
        };
    };

    unstable-packages = final: _prev: {
      unstable = import inputs.nixpkgs-unstable {
        system = final.stdenv.hostPlatform.system;
        config.allowUnfree = true;
      };
    };
  };
in {
  flake.overlays = overlays;

  perSystem = {system, ...}: {
    _module.args.pkgs = import inputs.nixpkgs {
      inherit system;
      overlays = [
        overlays.additions
        overlays.modifications
      ];
      config = {
        allowUnfree = true;
        permittedInsecurePackages = [
          "electron-41.10.7"
          "firefox-esr-140-bin-unwrapped-140.17.0esr"
        ];
      };
    };
  };
}
