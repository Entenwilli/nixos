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

  # Upstream only verifies the broker certificate when a client certificate
  # (mTLS) is configured; otherwise it uses CERT_NONE and disables hostname
  # checks. Always verify, unless tls_allow_insecure is explicitly set.
  postPatch = ''
    substituteInPlace lnxlink/mqtt.py \
      --replace-fail "cert_reqs = ssl.CERT_NONE" "cert_reqs = ssl.CERT_REQUIRED" \
      --replace-fail "if ca_certs is None:" \
        "if self.config[\"mqtt\"][\"auth\"].get(\"tls_allow_insecure\", False):"
  '';

  passthru.updateScript = nix-update-script {
    attrPath = "lnxlink";
  };

  meta = with lib; {
    description = "Effortlessly manage your Linux machine using MQTT.";
    homepage = "https://github.com/bkbilly/lnxlink";
    license = licenses.mit;
  };
}
