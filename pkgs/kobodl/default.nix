{
  lib,
  python3Packages,
  fetchPypi,
  nix-update-script,
}:
python3Packages.buildPythonApplication rec {
  pname = "kobodl";
  version = "0.15.0";
  pyproject = true;

  src = fetchPypi {
    inherit pname version;
    hash = "sha256-4y34DltgsMzymK595SOiAuGrcNzO7oeGGzDZrEnfEfk=";
  };

  postPatch = ''
    sed -i -e '/"dataclasses</d' pyproject.toml
    substituteInPlace pyproject.toml \
      --replace-fail '"dataclasses-json<0.6.0"' '"dataclasses-json"' \
      --replace-fail '"flask==3.1.3"' '"flask"' \
      --replace-fail '"tabulate<0.9.0"' '"tabulate"' \
      --replace-fail '"setuptools>=75.8,<79.0"' '"setuptools"'
  '';

  build-system = [
    python3Packages.hatchling
  ];

  dependencies = with python3Packages; [
    click
    dataclasses-json
    flask
    pycryptodome
    requests
    tabulate
    setuptools
  ];

  passthru.updateScript = nix-update-script {
    attrPath = "kobodl";
  };

  meta = with lib; {
    description = "Download and remove DRM from Kobo ebooks and audiobooks";
    homepage = "https://github.com/subdavis/kobo-book-downloader";
    license = licenses.unlicense;
    mainProgram = "kobodl";
  };
}
