{
  self,
  inputs,
  lib,
  ...
}: {
  flake.nixosModules.llama = {
    pkgs,
    config,
    ...
  }: let
    qwen4 = {
      np = 1;
      hf = "unsloth/Qwen4-35B-A3B-GGUF:UD-IQ4_XS";
      alias = "Qwen 4";
      n-cpu-moe = 16;
      spec-type = "draft-mtp";
      spec-draft-n-max = 2;
      flash-attn = "on";
      cache-type-k = "q8_0";
      cache-type-v = "q8_0";
      models-max = 1;
      load-mode = "mmap";
      lazy-mode = "on";
      ot = "per_layer_token_embd=CPU";
      sleep-idle-seconds = 900;
      ctx-size = 98304;
      temp = 1.0;
      top-p = 0.95;
      top-k = 20;
      min-p = 0.0;
      fit-target = 256;
    };
    modelsPreset = {
      "Qwen4-35B-A3B" = qwen4;
      "Qwen4-35B-A3B-Long" =
        builtins.removeAttrs qwen4 ["spec-type" "spec-draft-n-max"]
        // {
          alias = "Qwen 4 Long";
          n-cpu-moe = 20;
          ctx-size = 262144;
        };
      "Qwen4-35B-A3B-UltraLong" =
        builtins.removeAttrs qwen4 ["spec-type" "spec-draft-n-max"]
        // {
          alias = "Qwen 4 Ultra Long";
          n-cpu-moe = 29;
          ctx-size = 524288;
        };
      "Qwen3.8-27B-Speed" = {
        np = 1;
        fit = "on";
        hf = "unsloth/Qwen3.8-27B-GGUF";
        hf-file = "Qwen3.8-27B-UD-IQ3_S.gguf";
        alias = "Qwen3.8 Speed";
        mmproj-offload = true;
        # kv-offload = true;
        flash-attn = "on";
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";
        models-max = 1;
        sleep-idle-seconds = 900;
        ctx-size = 65536;
        temp = 1.0;
        top-p = 0.95;
        top-k = 20;
        min-p = 0.0;
        parallel = 1;
        fit-target = 256;
      };
      "Qwen3.8-27B-Accuracy" = {
        np = 1;
        fit = "on";
        hf = "unsloth/Qwen3.8-27B-GGUF";
        hf-file = "Qwen3.8-27B-UD-Q4_K_S.gguf";
        alias = "Qwen3.8 Accuracy";
        mmproj-offload = true;
        kv-offload = true;
        flash-attn = "on";
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";
        models-max = 1;
        sleep-idle-seconds = 900;
        ctx-size = 65536;
        temp = 1.0;
        top-p = 0.95;
        top-k = 20;
        min-p = 0.0;
        parallel = 1;
        fit-target = 256;
      };

      "Gemma4-26B-A4B" = {
        np = 1;
        hf = "unsloth/gemma-4-26B-A4B-it-GGUF";
        hf-file = "gemma-4-26B-A4B-it-Q8_0.gguf";
        alias = "Gemma4";
        n-cpu-moe = 16;
        flash-attn = "on";
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";
        models-max = 1;
        sleep-idle-seconds = 900;
        ctx-size = 65536;
        temp = 1.0;
        top-p = 0.95;
        top-k = 64;
        parallel = 1;
        fit-target = 256;
      };
    };
    searxngPort = 8888;
    modelsPresetFile = pkgs.writeText "llama-models.ini" (lib.generators.toINI {} modelsPreset);
  in {
    imports = [
    ];

    options = {
      llama.enable = lib.mkEnableOption "Enable llama-cpp";
    };

    config = lib.mkIf config.llama.enable {
      services.open-webui = {
        enable = true;
        host = "0.0.0.0";
        openFirewall = true;
        port = 8081;
        environment = {
          WEBUI_AUTH = "False";
          ENABLE_WEB_SEARCH = "True";
          WEB_SEARCH_ENGINE = "searxng";
          SEARXNG_QUERY_URL = "http://127.0.0.1:${toString searxngPort}/search?q=<query>";
          WEB_SEARCH_RESULT_COUNT = "5";
        };
      };

      services.searx = {
        enable = true;
        package = pkgs.searxng;
        environmentFile = "/run/searx-secret/env";
        settings = {
          use_default_settings = true;
          general.instance_name = "SearXNG (local)";
          server = {
            bind_address = "127.0.0.1";
            port = searxngPort;
            secret_key = "$SEARX_SECRET_KEY";
            limiter = false;
            public_instance = false;
          };
          # Open WebUI queries the JSON API.
          search.formats = ["html" "json"];
        };
      };

      systemd.services.searx-secret = {
        description = "Generate SearXNG secret key";
        before = ["searx-init.service" "searx.service"];
        requiredBy = ["searx-init.service" "searx.service"];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          RuntimeDirectory = "searx-secret";
          RuntimeDirectoryMode = "0700";
          RuntimeDirectoryPreserve = "yes";
          UMask = "0077";
        };
        script = ''
          if [ ! -s /run/searx-secret/env ]; then
            echo "SEARX_SECRET_KEY=$(${pkgs.openssl}/bin/openssl rand -hex 32)" > /run/searx-secret/env
          fi
        '';
      };
      users.users.open-webui = {
        isSystemUser = true;
        group = "open-webui";
      };
      users.groups.open-webui = {};

      systemd.services.open-webui = {
        serviceConfig = {
          DynamicUser = lib.mkForce false;
          ProtectProc = lib.mkForce "default";
          User = "open-webui";
          Group = "open-webui";
        };
      };

      services.llama-cpp = {
        enable = true;
        package = pkgs.unstable.llama-cpp-vulkan.overrideAttrs (oldAttrs: {
          cmakeFlags =
            (lib.filter (flag: !(lib.strings.hasInfix "GGML_NATIVE" flag)) oldAttrs.cmakeFlags)
            ++ [
              (lib.cmakeFeature "CMAKE_C_FLAGS" "-march=znver5")
              (lib.cmakeFeature "CMAKE_CXX_FLAGS" "-march=znver5")
            ];
        });
        settings = {
          models-preset = modelsPresetFile;
        };
      };
      systemd.services.llama-cpp = {
        environment = {
          HOME = "/var/lib/llama-cpp";
          XDG_CACHE_HOME = "/var/cache/llama-cpp";
          MESA_SHADER_CACHE_DIR = "/var/cache/llama-cpp";
        };
        serviceConfig.DynamicUser = lib.mkForce false;
      };

      environment.persistence."/persistent".directories = lib.mkIf config.impermanence.enable [
        "/var/cache/llama-cpp"
        "/var/lib/open-webui"
      ];

      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x1002", ATTR{device}=="0x7550", ATTR{power_dpm_force_performance_level}="high"
      '';

      powerManagement.cpuFreqGovernor = "performance";
    };
  };
}
