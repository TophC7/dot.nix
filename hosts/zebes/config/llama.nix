{
  host,
  lib,
  pkgs,
  ...
}:
let
  port = 11434;

  # ponytail: pinned ahead of nixpkgs (1.1.0) for Qwen4 (`qwen4exp`, llama.cpp >= 2026-12-03);
  # drop the override once nixpkgs ships >= 1.1.1.
  llamaBuild = {
    number = "12977";
    commit = "1579b02";
  };
  llama-cpp = pkgs.llama-cpp-vulkan.overrideAttrs (old: {
    version = "1.1.1";
    src = pkgs.fetchFromGitHub {
      owner = "ggml-org";
      repo = "llama.cpp";
      tag = "v1.1.1";
      hash = "sha256-TbaztJwADE4M3BsdAQ/tz44UuzHWDRU6uWZWInzjgLw=";
    };
    npmDepsHash = "sha256-ogXf1Ay3TnCLbkMcXVHdZhxL3PzJdlMT+RyXpcy/Qrw=";
    cmakeFlags =
      builtins.filter (
        flag: !(lib.hasPrefix "-DLLAMA_BUILD_NUMBER" flag || lib.hasPrefix "-DLLAMA_BUILD_COMMIT" flag)
      ) old.cmakeFlags
      ++ [
        (lib.cmakeFeature "LLAMA_BUILD_NUMBER" llamaBuild.number)
        (lib.cmakeFeature "LLAMA_BUILD_COMMIT" llamaBuild.commit)
      ];
  });
in
{
  services.llama-cpp = {
    enable = true;
    # Vulkan for Qwen4-35B-A3B: on RDNA3, Vulkan decodes MoE models well ahead of
    # ROCm (W7800 Vulkan 73 t/s vs W7900 ROCm 54 t/s, day-one reports). The cost
    # lands on the Qwen3.8-27B presets: Vulkan's flash attention over a q8_0 KV
    # cache collapses with depth (prompt processing 283 → 69 t/s at 32k), where
    # ROCm held 752 → 537 t/s. Revert to `pkgs.llama-cpp-rocm` for the 27B.
    package = llama-cpp;
    settings = {
      host = host.ip;
      inherit port;

      # Router mode keeps model selection out of this service definition.
      models-preset = "/etc/llama/models.ini";
      models-max = 1;

      # Pi owns tools and UI. llama-server only provides inference transport.
      no-webui = true;
      no-slots = true;
      cors-origins = "localhost";
    };
  };

  # The GPU belongs to llama-server alone. Any other Vulkan/ROCm user (even a
  # quick llama-bench over ssh) competes for the 16 GB VRAM, the driver evicts
  # the idle model to system RAM, and the next request stalls ~100 s while it
  # pages back. udev drops the default world access on the compute nodes; only
  # this service gets the `render` group. Root and privileged containers still
  # bypass device permissions.
  services.udev.extraRules = ''
    SUBSYSTEM=="drm", KERNEL=="renderD*", GROUP="render", MODE="0660"
    KERNEL=="kfd", GROUP="render", MODE="0660"
  '';

  # Runtime PM suspends the idle dGPU after 5 s, and suspending first evicts every
  # VRAM buffer to system RAM: the resident model (~15 GB) sat in GTT between
  # requests, squeezing RAM into swap and slowing prompt processing after resume.
  boot.kernelParams = [ "amdgpu.runpm=0" ];

  # Quieter llama-server. Measured on a 14k-token prompt with greedy output:
  #   stock (244 W):           695 t/s prompt, 26.5 t/s decode, ~240 W, 91 °C junction
  #   219 W cap (driver floor): 677 t/s prompt, 26.2 t/s decode, ~212 W, 85 °C junction
  #   + 2000 MHz core clock:    646 t/s prompt, 25.2 t/s decode, ~185 W, 79 °C junction
  # Overdrive (the driver's boot mask plus bit 0x4000) is what allows the clock cap.
  # No undervolt: -50 to -75 mV changed greedy output on long prompts that stock
  # voltage reproduced exactly, i.e. silent compute errors.
  hardware.amdgpu.overdrive = {
    enable = true;
    ppfeaturemask = "0xfff7ffff";
  };
  systemd.services.gpu-tune = {
    description = "Apply RX 7900 GRE clock and power caps";
    wantedBy = [ "multi-user.target" ];
    before = [ "llama-cpp.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = pkgs.writeScript "gpu-tune" ''
        #!${lib.getExe pkgs.fish}
        set dev /sys/bus/pci/devices/0000:09:00.0
        set cap $dev/hwmon/hwmon*/power1_cap
        echo 219000000 > $cap
        echo "s 1 2000" > $dev/pp_od_clk_voltage
        echo c > $dev/pp_od_clk_voltage
      '';
    };
  };

  systemd.services.llama-cpp = {
    environment = {
      HOME = "/var/lib/llama-cpp";
      XDG_CACHE_HOME = "/var/cache/llama-cpp";
    };
    serviceConfig = {
      RestartSec = lib.mkForce "5s";
      SupplementaryGroups = [ "render" ];
    };
  };

  networking.firewall.allowedTCPPorts = [ port ];
}
