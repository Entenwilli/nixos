{
  lib,
  python3Packages,
  fetchPypi,
  nix-update-script,
}:
python3Packages.buildPythonApplication rec {
  pname = "kobodl";
  version = "0.14.1";
  pyproject = true;

  src = fetchPypi {
    inherit pname version;
    hash = "sha256-bbesVk1yReahMwKZm8sRRiI8aAWBt5mB+wymA/QrxtI=";
  };

  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail 'dataclasses = "<1.0.0"' "" \
      --replace-fail 'dataclasses-json = "<0.6.0"' 'dataclasses-json = "*"' \
      --replace-fail 'flask = "3.1.3"' 'flask = "*"' \
      --replace-fail 'tabulate = "<0.9.0"' 'tabulate = "*"' \
      --replace-fail 'setuptools = ">=75.8,<79.0"' 'setuptools = "*"'
  '';

  build-system = [
    python3Packages.poetry-core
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
