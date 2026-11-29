{
  lib,
  python3Packages,
  fetchPypi,
  pkgs,
  nix-update-script,
}:
python3Packages.buildPythonApplication rec {
  pname = "lnxlink";
  version = "2026.10.0";
  pyproject = true;

  src = fetchPypi {
    inherit pname version;
    hash = "sha256-ovR+ux83j2wmsPOaSo4vA4T33jHxz3P0fKaDQmA5608=";
  };

  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail "setuptools~=68.0.0" "setuptools" \
      --replace-fail "wheel~=0.40.0" "wheel" \
      --replace-fail '"asyncio>=3.4.3",' ""
  '';

  nativeBuildInputs = [
    python3Packages.setuptools
    python3Packages.wheel
    pkgs.wrapGAppsHook4
  ];

  propagatedBuildInputs = with python3Packages; [
    pyyaml
    aiohttp
    beaupy
    distro
    inotify
    jc
    jeepney
    paho-mqtt
    psutil
    requests

    pygobject3
    speechrecognition
    docker
    sdbus-networkmanager
    ewmh
    flask
    opencv4
    pulsectl
    pyalsaaudio
    xlib
    vdf
    waitress
  ];

  passthru.updateScript = nix-update-script {
    attrPath = "lnxlink";
  };

  meta = with lib; {
    description = "Effortlessly manage your Linux machine using MQTT.";
    homepage = "https://github.com/bkbilly/lnxlink";
    license = licenses.mit;
  };
}
