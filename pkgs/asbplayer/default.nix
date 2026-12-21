{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchPnpmDeps,
  pnpmConfigHook,
  pnpm_11,
  nodejs_24,
  zip,
  nix-update-script,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "asbplayer";
  version = "1.25.0";

  addonId = "{e4b27483-2e73-4762-b2ec-8d988a143a40}";

  src = fetchFromGitHub {
    owner = "asbplayer";
    repo = "asbplayer";
    tag = "v${finalAttrs.version}";
    hash = "sha256-hCz46sKsjZTYukvGTMRAEMclD0BvXg8mmg68iXYcNpQ=";
  };

  patches = [
    # Firefox records audio clips from MKVs with laced audio blocks (mkvmerge's default) choppily.
    # Records from an audio-only, unlaced in-memory copy instead.
    # https://github.com/asbplayer/asbplayer/issues/1093
    ./firefox-laced-mkv-audio-fix.patch
  ];

  # Only the extension and the workspace packages it depends on.
  pnpmWorkspaces = ["@project/extension..."];

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src pnpmWorkspaces;
    pnpm = pnpm_11;
    fetcherVersion = 5;
    hash = "sha256-VM6VyzNvelPHvNaX8M/WVsbmcnPgiOfzIz0ObO/Pmkg=";
  };

  nativeBuildInputs = [
    nodejs_24
    pnpm_11
    pnpmConfigHook
    zip
  ];

  buildPhase = ''
    runHook preBuild

    pnpm --filter @project/extension exec wxt prepare
    pnpm --filter @project/extension run build:firefox

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    dst="$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
    mkdir -p "$dst"
    cd extension/.output/firefox-mv2
    find . -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
    find . -type f | LC_ALL=C sort | zip -q -X -D "$dst/${finalAttrs.addonId}.xpi" -@

    runHook postInstall
  '';

  passthru = {
    inherit (finalAttrs) addonId;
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
})
