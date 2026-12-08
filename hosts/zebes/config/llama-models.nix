{
  lib,
  pkgs,
  ...
}:
let
  modelDir = "/store/llama/models";
  coreFiles = [
    {
      repository = "ISTA-DASLab/Qwen3.8-27B-GSQ-RCO-GGUF";
      revision = "d562806dbafae37109975e970aae91b43e73b440";
      name = "Qwen3.8-27B-GSQ-RCO-IQ3_S-mtp.gguf";
      sha256 = "58fd826723939933dc86f45b7fe04545cbc2de1c70f6fe2cdd3858c87a98c12f";
    }
    {
      repository = "ISTA-DASLab/Qwen3.8-27B-GSQ-RCO-GGUF";
      revision = "d562806dbafae37109975e970aae91b43e73b440";
      name = "mmproj-Qwen3.8-27B-BF16.gguf";
      sha256 = "13cb7bebccbd04afc8f4090cb949ecf8937cdf7377c5799b1a0c594e7c0d3e16";
    }
    {
      repository = "huihui-ai/Huihui-Qwen3.8-27B-abliterated-GGUF";
      revision = "b146b417080fd3e0e842e9539e69921707360aae";
      name = "Huihui-Qwen3.8-27B-abliterated-GSQ-RCO-IQ3_S.gguf";
      sha256 = "329e01fc79dc8a49465e40adef8ed925935093b3dc8f7ee6da0c88ac7b5d3692";
    }
  ];
  extraFiles = [
    {
      repository = "synthetic0x/Qwen4-35B-A3B-Heretic-GGUF";
      revision = "a48af1560c0dc43d2269f7db183f138c12912fb8";
      name = "Qwen4-35B-A3B-Heretic-IQ2_M.gguf";
      sha256 = "5e1c617864bac1d6fd6c7c605bc0b29fe6739bdf45875a719353ca7bf46e9528";
    }
    {
      repository = "synthetic0x/Qwen4-35B-A3B-Heretic-GGUF";
      revision = "a48af1560c0dc43d2269f7db183f138c12912fb8";
      name = "mtp-Qwen4-35B-A3B-Heretic-Q4_K_M.gguf";
      sha256 = "86d6f2235f273d3a3ed625bd2c42ba2269ea8e77ed6df2e175d180bf966e4d27";
    }
    {
      repository = "synthetic0x/Qwen4-35B-A3B-Heretic-GGUF";
      revision = "a48af1560c0dc43d2269f7db183f138c12912fb8";
      name = "Qwen4-35B-A3B-Heretic-IQ3_XXS.gguf";
      sha256 = "f4463281b6579dd486ee896514caf79cf1c89c9860de67472d2bf0946055bf88";
    }
    {
      repository = "synthetic0x/Qwen4-35B-A3B-Heretic-GGUF";
      revision = "a48af1560c0dc43d2269f7db183f138c12912fb8";
      name = "mmproj-Qwen4-35B-A3B-Heretic-BF16.gguf";
      sha256 = "52b5772e3d014de618001015fda403c6ce68738bf244c4ee2f6bee2c2b2ac4d1";
    }
    {
      repository = "huihui-ai/Huihui-Qwen3.8-27B-abliterated-GGUF";
      revision = "c4b90228246aef7ecc6cb2be9d80575a911a0f3a";
      name = "Huihui-Qwen3.8-27B-abliterated-Underdog-Saluki-Swift-1.5-IQ2.gguf";
      sha256 = "b1a6c9e8f2f941bd71eff32681fa751caa66ff3e71c55cbb646f7e88eb3d3999";
    }
    {
      repository = "bigatuna/Qwen3.5-9b-Sushi-Coder-RL-GGUF";
      revision = "c29d1417c6fead5838a928ccf3c5735a2604d0e2";
      name = "Qwen3.5-9b-Sushi-Coder-RL.Q8_0.gguf";
      sha256 = "e7c908a04634b895ada9be7efbdb3649cc146adea07b4438b964131f67c68bb4";
    }
    {
      repository = "bigatuna/Qwen3.5-9b-Sushi-Coder-RL-GGUF";
      revision = "c29d1417c6fead5838a928ccf3c5735a2604d0e2";
      name = "Qwen3.5-9b-Sushi-Coder-RL.BF16-mmproj.gguf";
      sha256 = "002e0f739eb83dd3a2bd8d9bb58909c0a85aa571ca0b3b140bece1c010535d6c";
    }
    {
      repository = "Jackrong/Qwopus3.5-9B-Coder-GGUF";
      revision = "0a758aadac96f341f2f6554a615040e5d39a6e38";
      name = "Qwopus3.5-9B-coder-Exp-Q8_0.gguf";
      sha256 = "1fb4a8bd2b5f0680c0ddc866d1bb1e9b70c0c43132480bc14b0d1612210d8f51";
    }
    {
      repository = "Jackrong/Qwopus3.5-9B-Coder-GGUF";
      revision = "0a758aadac96f341f2f6554a615040e5d39a6e38";
      name = "mmproj-F32.gguf";
      target = "Qwopus3.5-9B-coder-mmproj-F32.gguf";
      sha256 = "5c769161b31697b6a2d83d8a806f37ee8ee7104bca15313c608dc53359fa0ef2";
    }
  ];
  downloadFile =
    file:
    let
      target = file.target or file.name;
    in
    ''
      set target "${modelDir}/${target}"
      set partial "$target.part"

      echo "Verifying ${target}"
      if valid "${file.sha256}" "$target"
        ${pkgs.coreutils}/bin/chown root:root "$target"
        ${pkgs.coreutils}/bin/chmod 0444 "$target"
      else
        ${pkgs.coreutils}/bin/rm -f "$target"
        echo "Downloading ${target}"
        ${lib.getExe pkgs.curl} \
          --continue-at - \
          --connect-timeout 30 \
          --fail-with-body \
          --location \
          --output "$partial" \
          --retry 5 \
          --retry-all-errors \
          --show-error \
          --silent \
          "https://huggingface.co/${file.repository}/resolve/${file.revision}/${file.name}"

        if not valid "${file.sha256}" "$partial"
          echo "${target} failed SHA-256 verification" >&2
          ${pkgs.coreutils}/bin/rm -f "$partial"
          exit 1
        end

        ${pkgs.coreutils}/bin/mv "$partial" "$target"
        ${pkgs.coreutils}/bin/chown root:root "$target"
        ${pkgs.coreutils}/bin/chmod 0444 "$target"
      end
    '';
  provisionFiles =
    name: files:
    pkgs.writeScript name ''
      #!${lib.getExe pkgs.fish}

      function valid --argument-names hash path
        test -f "$path"; and echo "$hash  $path" | ${pkgs.coreutils}/bin/sha256sum --check --status
      end

      ${pkgs.coreutils}/bin/mkdir -p ${modelDir}
      ${lib.concatMapStringsSep "\n\n" downloadFile files}
    '';
  provisionCoreModels = provisionFiles "provision-llama-models" coreFiles;
  provisionExtraModels = provisionFiles "provision-extra-llama-models" extraFiles;
in
{
  # Qwen3.8-27B keeps 16 full-attention layers (vs 8 on the 9B): 128k KV does
  # not fit beside its 10.8 GB weights in 16 GB VRAM; 64k at q8_0 does. The MTP
  # head stays idle: its draft context runs ROCm out of memory at 64k.
  # The 2-bit Saluki build (7.4 GiB) frees enough VRAM for 128k at q8_0.
  # Qwen4-35B-A3B keeps its 20B n-gram table on disk (llama.cpp's default lazy
  # mode), so only the core weights count against VRAM. Estimated, not measured:
  # IQ3_XXS ~12.9 GiB leaves no room for the MTP head (~1.2 GiB plus its own
  # context), so speed rides on IQ2_M + MTP and quality on IQ3_XXS without it.
  # The vision projector (~0.9 GiB) is downloaded but left out of both for now.
  environment.etc."llama/models.ini".text = ''
    version = 1

    [*]
    ctx-size = 131072
    parallel = 1
    flash-attn = on
    cache-type-k = f16
    cache-type-v = f16

    threads = 8
    threads-batch = 8
    batch-size = 4096
    ubatch-size = 1024

    temp = 0.6
    top-k = 20
    top-p = 0.95
    min-p = 0
    presence-penalty = 0

    jinja = true
    reasoning-format = deepseek

    # Hindsight and Axophyte share the resident model with agent sessions; their
    # requests evict the slot, and a 40k-token Qwen3.8-27B state is ~2 GB. At 2 GB
    # the evicted session was dropped and re-prefilled (287 s at 40k); 12 GB keeps
    # several sessions restorable in ~1 s.
    cache-ram = 12288
    ctx-checkpoints = 8
    checkpoint-min-step = 4096

    [qwen3.8-27b-abliterated]
    model = ${modelDir}/Huihui-Qwen3.8-27B-abliterated-GSQ-RCO-IQ3_S.gguf
    mmproj = ${modelDir}/mmproj-Qwen3.8-27B-BF16.gguf
    image-min-tokens = 1024
    gpu-layers = 99
    fit = off
    ctx-size = 65536
    cache-type-k = q8_0
    cache-type-v = q8_0
    load-on-startup = true

    [qwen3.8-27b-abliterated-saluki]
    model = ${modelDir}/Huihui-Qwen3.8-27B-abliterated-Underdog-Saluki-Swift-1.5-IQ2.gguf
    mmproj = ${modelDir}/mmproj-Qwen3.8-27B-BF16.gguf
    image-min-tokens = 1024
    gpu-layers = 99
    fit = off
    cache-type-k = q8_0
    cache-type-v = q8_0

    [qwen3.8-27b]
    model = ${modelDir}/Qwen3.8-27B-GSQ-RCO-IQ3_S-mtp.gguf
    mmproj = ${modelDir}/mmproj-Qwen3.8-27B-BF16.gguf
    image-min-tokens = 1024
    gpu-layers = 99
    fit = off
    ctx-size = 65536
    cache-type-k = q8_0
    cache-type-v = q8_0

    [qwen4-35b-abliterated]
    model = ${modelDir}/Qwen4-35B-A3B-Heretic-IQ2_M.gguf
    model-draft = ${modelDir}/mtp-Qwen4-35B-A3B-Heretic-Q4_K_M.gguf
    spec-type = draft-mtp
    spec-draft-n-max = 2
    gpu-layers = 99
    fit = off
    ctx-size = 65536
    cache-type-k = q8_0
    cache-type-v = q8_0
    cache-type-k-draft = q8_0
    cache-type-v-draft = q8_0
    batch-size = 2048
    ubatch-size = 512
    backend-sampling = true
    temp = 1.0

    [qwen4-35b-abliterated-iq3]
    model = ${modelDir}/Qwen4-35B-A3B-Heretic-IQ3_XXS.gguf
    gpu-layers = 99
    fit = off
    ctx-size = 65536
    batch-size = 2048
    ubatch-size = 512
    backend-sampling = true
    temp = 1.0

    [qwopus3.5-9b-coder]
    model = ${modelDir}/Qwopus3.5-9B-coder-Exp-Q8_0.gguf
    mmproj = ${modelDir}/Qwopus3.5-9B-coder-mmproj-F32.gguf
    image-min-tokens = 1024
    gpu-layers = 99
    fit = off

    [qwen3.5-9b-sushi-coder-rl]
    model = ${modelDir}/Qwen3.5-9b-Sushi-Coder-RL.Q8_0.gguf
    mmproj = ${modelDir}/Qwen3.5-9b-Sushi-Coder-RL.BF16-mmproj.gguf
    image-min-tokens = 1024
    gpu-layers = 99
    fit = off
  '';

  systemd.services = {
    llama-models = {
      description = "Provision required llama.cpp models";
      requires = [ "store.mount" ];
      after = [
        "network-online.target"
        "store.mount"
      ];
      wants = [ "network-online.target" ];
      unitConfig.RequiresMountsFor = modelDir;
      serviceConfig = {
        Type = "oneshot";
        ExecStart = provisionCoreModels;
        RemainAfterExit = true;
        TimeoutStartSec = "30min";
      };
    };

    llama-models-extra = {
      description = "Provision optional llama.cpp models";
      wantedBy = [ "multi-user.target" ];
      requires = [ "store.mount" ];
      after = [
        "llama-cpp.service"
        "network-online.target"
        "store.mount"
      ];
      wants = [ "network-online.target" ];
      unitConfig.RequiresMountsFor = modelDir;
      serviceConfig = {
        Type = "exec";
        ExecStart = provisionExtraModels;
        Restart = "on-failure";
        RestartSec = "1min";
      };
    };

    llama-cpp = {
      requires = [ "llama-models.service" ];
      after = [ "llama-models.service" ];
    };
  };
}
