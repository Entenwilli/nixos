{...}: {
  flake.nixosModules.languagetool = {
    config,
    pkgs,
    lib,
    ...
  }: let
    gatewayScript = pkgs.writeText "languagetool-gateway.py" ''
      import http.client
      import hmac
      import os
      import socketserver
      from http.server import BaseHTTPRequestHandler

      SECRET = os.environ["LANGUAGETOOL_PATH_SECRET"]
      PREFIX = "/" + SECRET
      BACKEND_HOST = "127.0.0.1"
      BACKEND_PORT = 8081

      HOP_BY_HOP = {
          "connection",
          "keep-alive",
          "proxy-authenticate",
          "proxy-authorization",
          "te",
          "trailers",
          "transfer-encoding",
          "upgrade",
          "host",
      }


      def strip_secret_prefix(path):
          if len(path) < len(PREFIX) or not hmac.compare_digest(path[: len(PREFIX)], PREFIX):
              return None
          rest = path[len(PREFIX):]
          if rest == "":
              return "/"
          if rest[0] == "/":
              return rest
          if rest[0] == "?":
              return "/" + rest
          return None


      class Handler(BaseHTTPRequestHandler):
          protocol_version = "HTTP/1.1"

          def _proxy(self):
              upstream_path = strip_secret_prefix(self.path)
              if upstream_path is None:
                  self.send_response(404)
                  self.send_header("Content-Length", "0")
                  self.end_headers()
                  return

              length = int(self.headers.get("Content-Length", 0) or 0)
              body = self.rfile.read(length) if length else None
              headers = {
                  k: v for k, v in self.headers.items() if k.lower() not in HOP_BY_HOP
              }

              conn = http.client.HTTPConnection(BACKEND_HOST, BACKEND_PORT, timeout=120)
              try:
                  conn.request(self.command, upstream_path, body=body, headers=headers)
                  resp = conn.getresponse()
                  resp_body = resp.read()
              finally:
                  conn.close()

              self.send_response(resp.status)
              for k, v in resp.getheaders():
                  if k.lower() not in HOP_BY_HOP:
                      self.send_header(k, v)
              self.end_headers()
              self.wfile.write(resp_body)

          def do_GET(self):
              self._proxy()

          def do_POST(self):
              self._proxy()

          def log_message(self, format, *args):
              pass


      class Server(socketserver.ThreadingMixIn, socketserver.TCPServer):
          allow_reuse_address = True


      if __name__ == "__main__":
          with Server(("127.0.0.1", 8090), Handler) as httpd:
              httpd.serve_forever()
    '';
  in {
    options.languagetool.enable = lib.mkEnableOption "Enable languagetool";

    config = lib.mkIf config.languagetool.enable {
      sops.secrets."languagetool-path-secret" = {
        restartUnits = ["languagetool-gateway.service"];
      };

      systemd.services.languagetool-gateway = {
        description = "LanguageTool secret-path reverse proxy";
        wantedBy = ["multi-user.target"];
        after = ["network.target" "languagetool.service"];
        serviceConfig = {
          Type = "simple";
          DynamicUser = true;
          ExecStart = "${pkgs.python3}/bin/python3 ${gatewayScript}";
          EnvironmentFile = config.sops.secrets."languagetool-path-secret".path;
          Restart = "on-failure";
        };
      };

      systemd.tmpfiles.settings.languagetool = {
        "/srv/data/languagetool".d = {
          user = "root";
          group = "root";
          mode = "0755";
        };
        "/srv/data/languagetool/ngrams".d = {
          user = "root";
          group = "root";
          mode = "0755";
        };
      };

      systemd.services.languagetool-ngrams = {
        description = "Download LanguageTool n-gram data";
        before = ["languagetool.service"];
        after = ["network-online.target"];
        wants = ["network-online.target"];
        path = [pkgs.curl pkgs.unzip];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          set -euo pipefail

          target=/srv/data/languagetool/ngrams

          download() {
            lang=$1
            file=$2

            if [ -d "$target/$lang/1grams" ]; then
              echo "n-gram data for $lang already present, skipping"
              return
            fi

            rm -rf "$target/$lang"

            tmp=$(mktemp -d -p /srv/data/languagetool)
            trap 'rm -rf "$tmp"' RETURN

            curl --fail --retry 3 --retry-all-errors -L -o "$tmp/$file" \
              "https://languagetool.org/download/ngram-data/$file"
            mkdir -p "$tmp/extracted"
            unzip -q "$tmp/$file" -d "$tmp/extracted"

            mkdir -p "$target/$lang"
            if [ -d "$tmp/extracted/1grams" ]; then
              # zip contains 1grams/2grams/3grams directly
              mv "$tmp/extracted"/* "$target/$lang/"
            else
              # zip wraps its content in a single locale-named directory
              # (e.g. en-US/1grams) instead of exposing 1grams directly
              wrapper=$(find "$tmp/extracted" -mindepth 1 -maxdepth 1 -type d)
              if [ -z "$wrapper" ] || [ "$(printf '%s\n' "$wrapper" | wc -l)" -ne 1 ] || [ ! -d "$wrapper/1grams" ]; then
                echo "Unexpected n-gram zip layout for $lang, aborting" >&2
                exit 1
              fi
              mv "$wrapper"/* "$target/$lang/"
            fi

            rm -rf "$tmp"
          }

          download en ngrams-en-20150817.zip
          download de ngrams-de-20150819.zip

          chmod -R a+rX "$target"
        '';
      };

      services.languagetool = {
        enable = true;
        port = 8081;
        settings = {
          languageModel = "/srv/data/languagetool/ngrams";
        };
        jvmOptions = ["-Xmx4g"];
      };

      systemd.services.languagetool = {
        after = ["languagetool-ngrams.service"];
        requires = ["languagetool-ngrams.service"];
      };

      services.traefik.dynamicConfigOptions = {
        http = {
          services.languagetoolService.loadBalancer.servers = [
            {
              url = "http://127.0.0.1:8090";
            }
          ];
          routers.languagetoolRouter = {
            entryPoints = ["websecure"];
            rule = "Host(`languagetool.fschwickerath.de`)";
            service = "languagetoolService";
            tls.certResolver = "resolver";
            middlewares = ["chainNoAnubis"];
          };
        };
      };
    };
  };
}
