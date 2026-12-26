# Gufo serves Mistral 5 Nano Preview Derisked (Blackfrost-Research/Nano-95B-A7B-DERISKED MXFP4_MOE)
# on Norion's Ryzen AI Max+ PRO 495 (gfx1151, 192 GB unified RAM) with MTP drafting and Pixtral BF16 vision.
#
# Model weights (~56 GiB) and disk prompt cache live on Norion's local RAID0 NVMe so cold loads
# take seconds instead of streaming over NFS.
{
  consts,
  host,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  gufo = inputs.gufo.packages.${pkgs.stdenv.hostPlatform.system}.release;
  norion = import ../../../../modules/features/agents/_norion-models.nix { norion = host; };
  served = lib.findFirst (m: m.id == norion.defaultModel) null norion.models;

  port = 11434;
  baseDir = "${consts.DATA_BASE_PATH}/gufo";
  modelDir = "${baseDir}/models/nemochonk-nano-95b-a7b-derisked";
  cacheDir = "${baseDir}/cache/nemochonk-nano-derisked";

  repository = "Zapdev-Labs/NemoChonk-Nano-95B-A7B-Preview-Derisked-GGUF";
  revision = "4fa3b1f6a47b6fc28325769fc6d5a8e34cf8f221";

  files = [
    {
      path = "MXFP4_MOE/";
      name = "Nano-95B-A7B-DERISKED-MXFP4_MOE-00001-of-00002.gguf";
      sha256 = "6535e76859f42d8ca4e03b695fddc73ad0dd5a8c5ff60b51e68ccac71c7bea37";
      finalSha256 = "c62e4a68eb536a1dddb6acd67f86880d02536da5ad342c0ec991cda16d27c032";
      upcast = true;
    }
    {
      path = "MXFP4_MOE/";
      name = "Nano-95B-A7B-DERISKED-MXFP4_MOE-00002-of-00002.gguf";
      sha256 = "2347b7c2ea584c62c260dd78cc17c0f1e0253f5783366803c4111bbfd3de5100";
      finalSha256 = "f94e7a978056a07fccf3879313ec686477c76e48b0a4f07f19fe5a8d8268b9dd";
      upcast = true;
    }
    {
      path = "MTP/";
      name = "mtp-Nano-95B-A7B-DERISKED-MXFP4-Q8_0.gguf";
      sha256 = "7bd6abf88c419ebe9cf149f7153d5e2845345828ec04c4fc4924101c5709ccb9";
      finalSha256 = "ab074b062dadfac5178a0a0df0510ba6892554ed657f6ead9baea67089ba3cf8";
      upcast = true;
    }
    {
      name = "mmproj-Nano-95B-A7B-DERISKED-BF16.gguf";
      sha256 = "1e991d73d32a85f90fadd28ece129e5a86eaa9cf0964d9538e2b8d55582eefbf";
    }
  ];

  provisionFile =
    file:
    let
      expectedSha = file.finalSha256 or file.sha256;
    in
    ''
      set target "${modelDir}/${file.name}"
      set partial "$target.part"

      echo "Verifying ${file.name}"
      if valid "${expectedSha}" "$target"
        ${pkgs.coreutils}/bin/chown gufo:gufo "$target"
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
          "https://huggingface.co/${repository}/resolve/${revision}/${file.path or ""}${file.name}"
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
        ${lib.optionalString (file.upcast or false) ''
          echo "Upcasting F16/Q8_0 control tensors to F32 in ${file.name}"
          ${lib.getExe pkgs.bun} ${./upcast-f32.js} "$partial"
          if not valid "${expectedSha}" "$partial"
            echo "${file.name} failed post-upcast SHA-256 verification" >&2
            ${pkgs.coreutils}/bin/rm -f "$partial"
            exit 1
          end
        ''}
        ${pkgs.coreutils}/bin/mv "$partial" "$target"
        ${pkgs.coreutils}/bin/chown gufo:gufo "$target"
        ${pkgs.coreutils}/bin/chmod 0444 "$target"
      end
    '';

  provision = pkgs.writeScript "provision-gufo-models" ''
    #!${lib.getExe pkgs.fish}

    function valid --argument-names hash path
      test -f "$path"; and echo "$hash  $path" | ${pkgs.coreutils}/bin/sha256sum --check --status
    end

    ${pkgs.coreutils}/bin/mkdir -p ${modelDir}
    ${lib.concatMapStringsSep "\n" provisionFile files}
    ${pkgs.systemd}/bin/systemctl start --no-block gufo.service
  '';
in
{
  # Expose gufo CLI on norion for `gufo diagnose`, `gufo bench`, and `gufo chat`.
  environment.systemPackages = [ gufo ];

  users.groups.gufo = { };
  users.users.gufo = {
    isSystemUser = true;
    group = "gufo";
    home = baseDir;
    extraGroups = [
      "render"
      "video"
    ];
  };

  systemd.tmpfiles.rules = [
    "d ${baseDir} 0755 gufo gufo -"
    "d ${baseDir}/models 0755 gufo gufo -"
    "d ${modelDir} 0755 gufo gufo -"
    "d ${baseDir}/cache 0755 gufo gufo -"
    "d ${cacheDir} 0750 gufo gufo -"
  ];

  systemd.services = {
    gufo-models = {
      description = "Download and verify Gufo model files (Mistral 5 Nano)";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      serviceConfig = {
        # Type=simple returns immediately so switch-to-configuration and boot never block on
        # multi-gigabyte downloads; RemainAfterExit keeps unrelated switches from re-hashing.
        Type = "simple";
        ExecStart = provision;
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "1min";
      };
    };

    gufo = {
      description = "Gufo inference server (Mistral 5 Nano / NemoChonk-Nano-95B-A7B)";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      unitConfig.ConditionPathExists = map (f: "${modelDir}/${f.name}") files;
      serviceConfig = {
        User = "gufo";
        Group = "gufo";
        SupplementaryGroups = [
          "render"
          "video"
        ];
        ExecStart = lib.concatStringsSep " " [
          (lib.getExe gufo)
          "serve"
          "--host"
          host.ip
          "--port"
          (toString port)
          "--no-download"
          "llm"
          "--model"
          "${modelDir}/Nano-95B-A7B-DERISKED-MXFP4_MOE-00001-of-00002.gguf"
          "--mtp-model"
          "${modelDir}/mtp-Nano-95B-A7B-DERISKED-MXFP4-Q8_0.gguf"
          "--mmproj"
          "${modelDir}/mmproj-Nano-95B-A7B-DERISKED-BF16.gguf"
          "--served-model-name"
          served.id
          "--served-model-name"
          "nemochonk-nano-95b-a7b-derisked"
          "--context"
          (toString served.contextWindow)
          "--sessions"
          "8"
          "--stream-experts=false"
          # 32 GiB RAM prompt cache + 64 GiB NVMe disk prompt cache
          "--cache-ram-bytes"
          "34359738368"
          "--cache-disk"
          cacheDir
          "--cache-disk-bytes"
          "68719476736"
        ];
        # Required by Gufo on unified-memory APUs to prevent kernel compaction stalls.
        LimitMEMLOCK = "infinity";
        Restart = "on-failure";
        RestartSec = "5s";
        TimeoutStartSec = "10min";
      };
    };
  };

  networking.firewall.allowedTCPPorts = [ port ];
}
