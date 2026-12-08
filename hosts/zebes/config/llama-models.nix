{
  lib,
  pkgs,
  ...
}:
let
  modelDir = "/store/llama/models";
  coreFiles = [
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
  ];
  extraFiles = [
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
  ];
  downloadFile =
    file:
    ''
      set target "${modelDir}/${file.name}"
      set partial "$target.part"

      echo "Verifying ${file.name}"
      if valid "${file.sha256}" "$target"
        ${pkgs.coreutils}/bin/chown root:root "$target"
        ${pkgs.coreutils}/bin/chmod 0444 "$target"
      else
        ${pkgs.coreutils}/bin/rm -f "$target"
        echo "Downloading ${file.name}"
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
          echo "${file.name} failed SHA-256 verification" >&2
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
  # Qwen4-35B-A3B keeps its 20B n-gram table on disk (llama.cpp's default lazy
  # mode), so only the core weights count against VRAM. Estimated, not measured:
  # IQ3_XXS ~12.9 GiB leaves no room for the MTP head (~1.2 GiB plus its own
  # context), so speed rides on IQ2_M + MTP and quality on IQ3_XXS without it.
  # The vision projector (~0.9 GiB) is downloaded but left out of both for now.
  # Only 10 of its 40 layers keep a growing KV cache (~2.7 GiB at 262k in q8_0),
  # so context is cheap: IQ2_M + MTP sat at 14.2 of 16 GiB with 64k q8_0, and
  # 256k at q4_0 should land near 15.1. q4_0 KV still passed needle recall out to
  # 939k in public tests; the 2-bit weights cost far more quality than the KV.
  # IQ3_XXS takes 128k at q8_0 for about what 64k at f16 cost.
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

    # Keep evicted sessions in RAM to avoid re-prefilling long prompts.
    cache-ram = 12288
    ctx-checkpoints = 8
    checkpoint-min-step = 4096

    [qwen4-35b-abliterated]
    load-on-startup = true
    model = ${modelDir}/Qwen4-35B-A3B-Heretic-IQ2_M.gguf
    model-draft = ${modelDir}/mtp-Qwen4-35B-A3B-Heretic-Q4_K_M.gguf
    spec-type = draft-mtp
    spec-draft-n-max = 2
    gpu-layers = 99
    fit = off
    ctx-size = 262144
    cache-type-k = q4_0
    cache-type-v = q4_0
    cache-type-k-draft = q4_0
    cache-type-v-draft = q4_0
    batch-size = 2048
    ubatch-size = 512
    backend-sampling = true
    temp = 1.0

    [qwen4-35b-abliterated-iq3]
    model = ${modelDir}/Qwen4-35B-A3B-Heretic-IQ3_XXS.gguf
    gpu-layers = 99
    fit = off
    ctx-size = 131072
    cache-type-k = q8_0
    cache-type-v = q8_0
    batch-size = 2048
    ubatch-size = 512
    backend-sampling = true
    temp = 1.0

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
