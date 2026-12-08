# PolyStrata serves Qwen4-35B-A3B (ISTA-DASLab GSQ-RCO IQ3_XXS) on Zebes' RX 7900 GRE.
#
# Measured on Zebes against llama.cpp Vulkan on the same files (one run each, thinking off):
#   llama.cpp 128k:     prompt  800-1110 tok/s, decode  64-76 tok/s, ~1 GiB spilled to GTT
#   PolyStrata 128k:    prompt 1350-1950 tok/s, decode  97-109 tok/s, no spill
#   PolyStrata 256k:    prompt 1130-1170 tok/s, decode  84-102 tok/s, no spill (this preset)
#   + BasinKV 256k:     prompt 320-580 tok/s at 96-188k (KV streamed from RAM): slower first token, not worth it
# Experts that don't fit in VRAM (~3k of 10.5k at 256k) are served from RAM; the n-gram table
# is read from NVMe row by row (--ple-direct), so neither costs VRAM.
{
  host,
  lib,
  pkgs,
  ...
}:
let
  polystrata = pkgs.callPackage ./package.nix { };
  zebes = import ../../../../modules/features/axophyte/_zebes-models.nix { zebes = host; };
  served = lib.findFirst (m: m.id == zebes.defaultModel) null zebes.models;

  port = 11434;
  modelDir = "/store/llama/models";
  stateDir = "/var/lib/polystrata";
  model = "${modelDir}/Qwen4-35B-A3B-GSQ-RCO-IQ3_XXS-00001-of-00002.gguf";
  mmproj = "${modelDir}/mmproj-Qwen4-35B-A3B-BF16.gguf";
  tokenizer = "${stateDir}/tokenizer";

  files = [
    # Stock Qwen4 at ~3.25 bpw (~100% of the base model on ISTA's five-task average),
    # with Qwen's Dec 7 MTP layer embedded (PolyStrata drafts with it by default).
    {
      repository = "ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF";
      revision = "44ffdcf79f095f919c39039aec829d7591813fe9";
      name = "Qwen4-35B-A3B-GSQ-RCO-IQ3_XXS-00001-of-00002.gguf";
      sha256 = "6c9edd5ee7913f23bb57160408b0f9c7acf9d92354b84dcaba7bdbc0a0e5b033";
    }
    # The n-gram table is shared by every GSQ-RCO build; the model's second shard links to it.
    {
      repository = "ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF";
      revision = "44ffdcf79f095f919c39039aec829d7591813fe9";
      path = "ngram/";
      name = "Qwen4-35B-A3B-ngram-Q8_0.gguf";
      sha256 = "537fac733dd303202d4d13e517fd27eb0726b4e6452a45ae6540fa5db067ba0e";
      links = [ "Qwen4-35B-A3B-GSQ-RCO-IQ3_XXS-00002-of-00002.gguf" ];
    }
    # Vision projector (Qwen4's image tower), read by the CPU picture reader.
    {
      repository = "ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF";
      revision = "44ffdcf79f095f919c39039aec829d7591813fe9";
      name = "mmproj-Qwen4-35B-A3B-BF16.gguf";
      sha256 = "93d26db1c905ea7fe0635cd85ff7622c477b94dc5d6fbe3f9926a14ad123d69a";
    }
  ];

  provisionFile =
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
          "https://huggingface.co/${file.repository}/resolve/${file.revision}/${file.path or ""}${file.name}"
        # A dropped connection keeps the partial file: the unit's next attempt resumes it.
        or begin
          echo "${file.name}: download interrupted, retrying later" >&2
          exit 1
        end

        if not valid "${file.sha256}" "$partial"
          echo "${file.name} failed SHA-256 verification" >&2
          ${pkgs.coreutils}/bin/rm -f "$partial"
          exit 1
        end

        ${pkgs.coreutils}/bin/mv "$partial" "$target"
        ${pkgs.coreutils}/bin/chown root:root "$target"
        ${pkgs.coreutils}/bin/chmod 0444 "$target"
      end
    ''
    + lib.concatMapStrings (link: ''
      ${pkgs.coreutils}/bin/ln -sfn "${file.name}" "${modelDir}/${link}"
    '') (file.links or [ ]);

  provision = pkgs.writeScript "provision-polystrata-models" ''
    #!${lib.getExe pkgs.fish}

    function valid --argument-names hash path
      test -f "$path"; and echo "$hash  $path" | ${pkgs.coreutils}/bin/sha256sum --check --status
    end

    ${pkgs.coreutils}/bin/mkdir -p ${modelDir}
    ${lib.concatMapStringsSep "\n" provisionFile files}
  '';

  # The server reads the tokenizer as files, extracted from the GGUF; the stamp redoes it
  # whenever the model changes. Runs as the server's own user, in its state directory.
  prepareTokenizer = pkgs.writeScript "polystrata-tokenizer" ''
    #!${lib.getExe pkgs.fish}
    set stamp "${tokenizer}/.model"
    set want "${model}:${(builtins.head files).sha256}"
    if test -f "${tokenizer}/vocab.json"; and test "$(cat $stamp 2>/dev/null)" = "$want"
      exit 0
    end
    echo "Extracting the tokenizer"
    ${pkgs.coreutils}/bin/rm -rf "${tokenizer}"
    ${lib.getExe' polystrata "polystrata-tokenizer"} --gguf "${model}" --out "${stateDir}"
    or exit 1
    echo "$want" > $stamp
  '';

  config = pkgs.writeText "polystrata.json" (
    builtins.toJSON {
      exe = "${polystrata}/${polystrata.engine}";
      args = [
        "--model"
        model
        "--max-context"
        (toString served.contextWindow)
        # Learned expert heat: which experts stay in VRAM across restarts.
        "--expert-profile"
        "${stateDir}/expert-profile.txt"
        "--kv"
        "q8_0"
        # ROCm never returns unmapped VRAM, so the KV cache is reserved whole at load.
        "--kv-whole"
        "--ple-direct"
        "--conversation-cache-mib"
        "8192"
        "--threads"
        "8"
      ];
      cwd = stateDir;
      inherit tokenizer;
      model_name = zebes.defaultModel;
      display_name = "Qwen4-35B-A3B GSQ-RCO IQ3_XXS";
      arch = "qwen4exp";
      log = "/var/log/polystrata/engine.log";
      lib_dirs = [ ];
      backend = "hip";
      host = host.ip;
      inherit port;
      open_browser = false;
      # Images on the CPU: no VRAM taken from the experts. Started with the first picture
      # (elastic) and capped at 300 tokens a picture, upstream's CPU default; more tokens
      # read finer detail but take seconds longer per image.
      vision = {
        exe = "${polystrata}/${polystrata.vision}";
        inherit mmproj model;
        gpu = false;
        elastic = true;
        max_tokens = 300;
        threads = 6;
      };
    }
  );
in
{
  systemd.services = {
    polystrata-models = {
      description = "Download PolyStrata's model files";
      requires = [ "store.mount" ];
      after = [
        "network-online.target"
        "store.mount"
      ];
      wants = [ "network-online.target" ];
      unitConfig.RequiresMountsFor = modelDir;
      serviceConfig = {
        Type = "oneshot";
        ExecStart = provision;
        RemainAfterExit = true;
        TimeoutStartSec = "2h";
        # Ride out network outages: retry until the files are in. `direct` keeps the
        # server's start job waiting through the retries instead of failing it.
        Restart = "on-failure";
        RestartSec = "1min";
        RestartMode = "direct";
      };
    };

    polystrata = {
      description = "PolyStrata inference server (Qwen4-35B-A3B)";
      wantedBy = [ "multi-user.target" ];
      requires = [ "polystrata-models.service" ];
      after = [
        "network-online.target"
        "polystrata-models.service"
        "gpu-tune.service"
      ];
      wants = [ "network-online.target" ];
      unitConfig.RequiresMountsFor = modelDir;
      environment.HOME = stateDir;
      serviceConfig = {
        ExecStartPre = prepareTokenizer;
        ExecStart = "${lib.getExe polystrata} --config ${config} --port ${toString port}";
        DynamicUser = true;
        # The only render-group member: see ../gpu.nix.
        SupplementaryGroups = [ "render" ];
        StateDirectory = "polystrata";
        LogsDirectory = "polystrata";
        Restart = "on-failure";
        RestartSec = "5s";
        # Loading reads ~15 GB and warms the expert cache.
        TimeoutStartSec = "10min";
      };
    };
  };

  networking.firewall.allowedTCPPorts = [ port ];
}
