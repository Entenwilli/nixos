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
    gsqDir = "/var/cache/llama-cpp/gsq-rco";
    gsqRepo = "https://huggingface.co/ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF/resolve/main";
    gsqQuant = "Q3_K";
    gsqModelFile = "Qwen4-35B-A3B-GSQ-RCO-${gsqQuant}-00001-of-00002.gguf";
    gsqNgramFile = "ngram/Qwen4-35B-A3B-ngram-BF16.gguf";
    gsqMmprojFile = "mmproj-Qwen4-35B-A3B-BF16.gguf";
    qwen4Gsq =
      builtins.removeAttrs qwen4 ["hf" "ot"]
      // {
        model = "${gsqDir}/${gsqModelFile}";
        mmproj = "${gsqDir}/${gsqMmprojFile}";
        no-mmproj-offload = true;
        alias = "Qwen 4 GSQ";
        load-mode = "none";
        threads = 8;
        n-cpu-moe = 8;
        spec-type = "ngram-map-k,draft-mtp";
        spec-draft-n-max = 2;
      };
    nemoDir = "/var/cache/llama-cpp/nemochonk";
    nemoRepo = "https://huggingface.co/unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF/resolve/main";
    nemoModelFile = "NemoChonk-Nano-95B-A7B-Preview-UD-IQ2_XXS.gguf";
    modelsPreset = {
      "Qwen4-35B-A3B" = qwen4;
      "Qwen4-35B-A3B-GSQ" = qwen4Gsq;
      "Qwen4-35B-A3B-GSQ-Long" =
        qwen4Gsq
        // {
          alias = "Qwen 4 GSQ Long";
          n-cpu-moe = 18;
          ctx-size = 262144;
        };
      "Qwen4-35B-A3B-GSQ-UltraLong" =
        qwen4Gsq
        // {
          alias = "Qwen 4 GSQ Ultra Long";
          n-cpu-moe = 33;
          ctx-size = 524288;
        };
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
        sleep-idle-seconds = 900;
        ctx-size = 65536;
        temp = 1.0;
        top-p = 0.95;
        top-k = 20;
        min-p = 0.0;
        parallel = 1;
        fit-target = 256;
      };

      "NemoChonk-Nano-95B-A7B" = {
        np = 1;
        model = "${nemoDir}/${nemoModelFile}";
        alias = "NemoChonk Nano";
        fit = "on";
        fit-target = 256;
        threads = 8;
        batch-size = 2048;
        ubatch-size = 2048;
        spec-type = "ngram-map-k";
        flash-attn = "on";
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";
        load-mode = "mmap";
        sleep-idle-seconds = 900;
        ctx-size = 65536;
        temp = 1.0;
        top-p = 1.0;
        min-p = 0.005;
        parallel = 1;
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

    shadercArchives = lib.mapAttrs (_: v: pkgs.fetchurl v) {
      shaderc = {
        url = "https://codeload.github.com/google/shaderc/tar.gz/b64fd42c4a2a9d501c47aca5d3571f7673a5e9cc";
        sha256 = "b0f73c2f50df5f24e78fae6d04f1e95131c65ea3ea13fd8998a317a5d632a51f";
      };
      glslang = {
        url = "https://codeload.github.com/KhronosGroup/glslang/tar.gz/e1b562a8bed273a02f30b59b66a5d499793cede5";
        sha256 = "907174a24713c6202c146f164bf81783f1fbc79c8cb821a30f18f159eb980312";
      };
      spirv-tools = {
        url = "https://codeload.github.com/KhronosGroup/SPIRV-Tools/tar.gz/ef96ed763b43b59b33b31b362f09a02b729fa1c9";
        sha256 = "82c62146083fd558735a3171cf97cfc47903ca7d368482e87f94bd44883c0f00";
      };
      spirv-headers = {
        url = "https://codeload.github.com/KhronosGroup/SPIRV-Headers/tar.gz/04fd3caa1e8267e4d95c806cad901181728e1006";
        sha256 = "392f4801409aad9c4f1b77745f179952fd6264e4c8bd0fc1bc45dfa6807bf6d0";
      };
    };
    shadercSources = pkgs.runCommand "ggml-vulkan-shaderc-sources" {} ''
      unpack() {
        mkdir -p "$2"
        tar -xzf "$1" --strip-components=1 -C "$2"
      }
      unpack ${shadercArchives.shaderc} "$out"
      unpack ${shadercArchives.glslang} "$out/third_party/glslang"
      unpack ${shadercArchives.spirv-tools} "$out/third_party/spirv-tools"
      unpack ${shadercArchives.spirv-headers} "$out/third_party/spirv-headers"
    '';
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
          version = "1.1.1-b13536";
          src = pkgs.fetchFromGitHub {
            owner = "ggml-org";
            repo = "llama.cpp";
            tag = "b13536";
            hash = "sha256-EZedM4kh8RUneIVhlsCGso6ip8EBiS1L7an37Oc9zKo=";
          };
          npmDepsHash = "sha256-DTRhawes52okfj8z8F5fhrU7KeAOUoxyAcb1xaaRyiw=";
          cmakeFlags =
            (lib.filter (flag:
              !(lib.strings.hasInfix "GGML_NATIVE" flag)
              && !(lib.strings.hasInfix "LLAMA_BUILD_NUMBER" flag)
              && !(lib.strings.hasInfix "LLAMA_BUILD_COMMIT" flag))
            oldAttrs.cmakeFlags)
            ++ [
              (lib.cmakeFeature "CMAKE_C_FLAGS" "-march=znver5")
              (lib.cmakeFeature "CMAKE_CXX_FLAGS" "-march=znver5")
              (lib.cmakeFeature "LLAMA_BUILD_NUMBER" "13536")
              (lib.cmakeFeature "LLAMA_BUILD_COMMIT" "165d8a2")
              (lib.cmakeFeature "GGML_VULKAN_SHADERC_SOURCE_DIR" "${shadercSources}")
            ];
        });
        settings = {
          models-preset = modelsPresetFile;
          models-max = 1;
        };
      };
      systemd.services.llama-cpp = {
        environment = {
          HOME = "/var/lib/llama-cpp";
          XDG_CACHE_HOME = "/var/cache/llama-cpp";
          MESA_SHADER_CACHE_DIR = "/var/cache/llama-cpp";
        };
        serviceConfig = {
          DynamicUser = lib.mkForce false;
          MemoryHigh = "24G";
          MemoryMax = "26G";
          OOMScoreAdjust = 900;
        };
      };

      systemd.services.llama-gsq-rco-download = {
        description = "Download Qwen4 GSQ-RCO GGUF files for llama-cpp";
        wantedBy = ["multi-user.target"];
        wants = ["network-online.target"];
        after = ["network-online.target"];
        path = [pkgs.curl pkgs.coreutils];
        serviceConfig = {
          Type = "simple";
          Restart = "on-failure";
          RestartSec = "5min";
        };
        script = ''
          set -eu
          mkdir -p ${gsqDir}/ngram
          for f in ${gsqModelFile} ${gsqNgramFile} ${gsqMmprojFile}; do
            if [ ! -s "${gsqDir}/$f" ]; then
              curl -fL --retry 5 -C - -o "${gsqDir}/$f.part" "${gsqRepo}/$f"
              mv "${gsqDir}/$f.part" "${gsqDir}/$f"
            fi
          done
          ln -sfn ${gsqDir}/${gsqNgramFile} \
            ${gsqDir}/Qwen4-35B-A3B-GSQ-RCO-${gsqQuant}-00002-of-00002.gguf
        '';
      };

      systemd.services.llama-nemochonk-download = {
        description = "Download NemoChonk Nano IQ2_XXS GGUF for llama-cpp";
        wantedBy = ["multi-user.target"];
        wants = ["network-online.target"];
        after = ["network-online.target"];
        path = [pkgs.curl pkgs.coreutils];
        serviceConfig = {
          Type = "simple";
          Restart = "on-failure";
          RestartSec = "5min";
        };
        script = ''
          set -eu
          mkdir -p ${nemoDir}
          f=${nemoModelFile}
          if [ ! -s "${nemoDir}/$f" ]; then
            curl -fL --retry 5 -C - -o "${nemoDir}/$f.part" "${nemoRepo}/$f"
            mv "${nemoDir}/$f.part" "${nemoDir}/$f"
          fi
        '';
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
