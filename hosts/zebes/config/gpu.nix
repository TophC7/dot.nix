# RX 7900 GRE: reserved for the inference server (./polystrata) and tuned to run quieter.
{ lib, pkgs, ... }:
{
  # The GPU belongs to the inference server alone. Any other ROCm/Vulkan user (even a
  # quick benchmark over ssh) competes for the 16 GB VRAM, the driver evicts the idle model
  # to system RAM, and the next request stalls while it pages back. udev drops the default
  # world access on the compute nodes; only the server gets the `render` group. Root and
  # privileged containers still bypass device permissions.
  services.udev.extraRules = ''
    SUBSYSTEM=="drm", KERNEL=="renderD*", GROUP="render", MODE="0660"
    KERNEL=="kfd", GROUP="render", MODE="0660"
  '';

  # Runtime PM suspends the idle dGPU after 5 s, and suspending first evicts every VRAM
  # buffer to system RAM: the resident model sat in GTT between requests, squeezing RAM
  # into swap and slowing prompt processing after resume.
  boot.kernelParams = [ "amdgpu.runpm=0" ];

  # Quieter inference. Measured with llama.cpp on a 14k-token prompt with greedy output:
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
}
