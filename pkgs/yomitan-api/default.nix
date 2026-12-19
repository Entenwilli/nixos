{
  applyPatches,
  fetchFromGitHub,
  stdenv,
  python3,
  nix-update-script,
  ...
}:
stdenv.mkDerivation rec {
  name = "yomitan-api";
  version = "unstable-${src.rev}-patched";

  src = applyPatches {
    src = fetchFromGitHub {
      owner = "yomidevs";
      repo = "yomitan-api";
      rev = "caeec2f88cdfc3deca58a699a0558e8e093886f4";
      hash = "sha256-2jxdGWeQADkSPVTxeW/a6av2wekl4JkhOzVg6xf/IBM=";
    };
    patches = [./state-dir.patch];
  };

  outputs = [
    "out"
  ];

  nativeBuildInputs = [
    python3
  ];

  buildCommand = ''
    # Copy script to output
    mkdir -p "$out/bin"
    cp $src/yomitan_api.py $out/bin/yomitan_api.py
    patchShebangs $out/bin/yomitan_api.py

    # Create native messaging hosts
    mkdir -p "$out/lib/mozilla/native-messaging-hosts"
    substituteAll "${./firefox-native-messaging-hosts.json}" "$out/lib/mozilla/native-messaging-hosts/yomitan_api.json"
  '';

  passthru.updateScript = nix-update-script {
    attrPath = "yomitan-api";
    extraArgs = ["--version=branch"];
  };
}
