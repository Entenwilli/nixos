{
  fetchurl,
  fetchFromGitHub,
  stdenv,
  libarchive,
  python3,
  mecab,
  mecab-ipadic-neologd,
  nix-update-script,
  ...
}:
stdenv.mkDerivation rec {
  name = "yomitan-mecab";
  version = "unstable-${src.rev}-patched";

  src = fetchFromGitHub {
    owner = "yomidevs";
    repo = "yomitan-mecab-installer";
    rev = "fe13416db7f1268e89c5072cb7a4db5576d59aba";
    hash = "sha256-dZvk8oFpc53DEYzbIASRhQcdJcINO7iUqY2lrx0p6Lg=";
  };

  unidict = fetchurl {
    url = "https://github.com/yomidevs/yomitan-mecab-installer/releases/download/unidic/unidic.zip";
    sha256 = "sha256-yXXin5Mpdub7nQC3TypbixLIJUrjw+Cn8DmyGprCKKY=";
  };

  outputs = [
    "out"
  ];

  runtimeDeps = [
    mecab
  ];

  nativeBuildInputs = [
    python3
  ];

  buildInputs = [
    libarchive
  ];

  buildCommand = ''
    # Copy script to output
    mkdir -p "$out/bin"
    cp $src/mecab.py $out/bin/mecab.py
    patchShebangs $out/bin/mecab.py

    # Copy dictionaries
    mkdir -p "$out/bin/data"
    bsdtar -xf $unidict -C $out/bin/data/

    mkdir -p "$out/bin/data/ipadic-neologd"
    cp -r ${mecab-ipadic-neologd}/* "$out/bin/data/ipadic-neologd/"

    cp $src/mecabrc $out/bin/mecabrc

    # Create native messaging hosts
    mkdir -p "$out/lib/mozilla/native-messaging-hosts"
    substituteAll "${./firefox-native-messaging-hosts.json}" "$out/lib/mozilla/native-messaging-hosts/yomitan_mecab.json"
  '';

  passthru.updateScript = nix-update-script {
    attrPath = "yomitan-mecab";
    extraArgs = ["--version=branch"];
  };
}
