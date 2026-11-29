{
  lib,
  stdenv,
  fetchurl,
  nix-update-script,
}:
stdenv.mkDerivation rec {
  pname = "asbplayer";
  version = "1.23.0";

  addonId = "{e4b27483-2e73-4762-b2ec-8d988a143a40}";

  src = fetchurl {
    url = "https://github.com/asbplayer/asbplayer/releases/download/v${version}/asbplayer_language_learning-${version}.xpi";
    sha256 = "sha256-xVcxvVedhLUMSPJKVVnaOVoa+ID6UkzeO9pPXKYW1xc=";
  };

  preferLocalBuild = true;
  allowSubstitutes = true;

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    dst="$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
    mkdir -p "$dst"
    install -v -m644 "$src" "$dst/${addonId}.xpi"

    runHook postInstall
  '';

  passthru = {
    inherit addonId;
    updateScript = nix-update-script {
      attrPath = "asbplayer";
      extraArgs = ["--flake" "--version-regex" "^v(\\d+\\.\\d+\\.\\d+)$"];
    };
  };

  meta = with lib; {
    homepage = "https://github.com/asbplayer/asbplayer";
    description = "Browser-based media player and Chrome extension for subtitle sentence mining";
    license = licenses.mit;
    platforms = platforms.all;
  };
}
