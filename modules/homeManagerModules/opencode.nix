{
  self,
  inputs,
  lib,
  ...
}: {
  flake.homeManagerModules.opencode = {
    pkgs,
    config,
    ...
  }: {
    imports = [
    ];

    options = {
      opencode.enable = lib.mkEnableOption "Enable opencode";
    };

    config = lib.mkIf config.opencode.enable {
      home.persistence."/persistent".directories = lib.mkIf config.impermanence.enable [
        ".local/share/opencode"
        ".local/state/opencode"
      ];

      programs.opencode = {
        enable = true;
        settings = {
          model = "llama.cpp/Qwen4-35B-A3B-GSQ-Long";
          mcp.searxng = {
            type = "local";
            command = ["${pkgs.mcp-searxng}/bin/mcp-searxng"];
            environment.SEARXNG_URL = "http://127.0.0.1:8888";
          };
          policies = [
            {
              action = "provider.use";
              resource = "*";
              effect = "deny";
            }
            {
              action = "provider.use";
              resource = "llama.cpp";
              effect = "allow";
            }
          ];
          providers = {
            "llama.cpp" = {
              package = "aisdk:@ai-sdk/openai-compatible";
              name = "LLaMA Local";
              settings.baseURL = "http://127.0.0.1:8080/v1";
              models = {
                "Qwen4-35B-A3B" = {
                  name = "Qwen4 35B-A3B";
                  # Must match ctx-size in nixosModules/llama.nix
                  limit = {
                    context = 98304;
                    output = 32768;
                  };
                };
                "Qwen4-35B-A3B-Long" = {
                  name = "Qwen4 35B-A3B Long";
                  # Must match ctx-size in nixosModules/llama.nix
                  limit = {
                    context = 262144;
                    output = 32768;
                  };
                };
                "Qwen4-35B-A3B-UltraLong" = {
                  name = "Qwen4 35B-A3B Ultra Long";
                  # Must match ctx-size in nixosModules/llama.nix
                  limit = {
                    context = 524288;
                    output = 32768;
                  };
                };
                "Qwen4-35B-A3B-GSQ" = {
                  name = "Qwen4 35B-A3B GSQ";
                  # Must match ctx-size in nixosModules/llama.nix
                  limit = {
                    context = 98304;
                    output = 32768;
                  };
                };
                "Qwen4-35B-A3B-GSQ-Long" = {
                  name = "Qwen4 35B-A3B GSQ Long";
                  # Must match ctx-size in nixosModules/llama.nix
                  limit = {
                    context = 262144;
                    output = 32768;
                  };
                };
                "Qwen4-35B-A3B-GSQ-UltraLong" = {
                  name = "Qwen4 35B-A3B GSQ Ultra Long";
                  # Must match ctx-size in nixosModules/llama.nix
                  limit = {
                    context = 524288;
                    output = 32768;
                  };
                };
                "NemoChonk-Nano-95B-A7B" = {
                  name = "NemoChonk Nano 95B-A7B";
                  # Must match ctx-size in nixosModules/llama.nix
                  limit = {
                    context = 65536;
                    output = 32768;
                  };
                };
                "Gemma4-26B-A4B" = {
                  name = "Gemma4-26B-A4B";
                  # Must match ctx-size in nixosModules/llama.nix
                  limit = {
                    context = 65536;
                    output = 16384;
                  };
                };
              };
            };
          };
        };
      };
    };
  };
}
