###############################################################
#
#  Caenus - Oracle VPS
#  NixOS VPS,  4vCPU, 24Ggb RAM, 200GB
#
#  Public IP
#
###############################################################

{
  lib,
  ...
}:
{
  imports = lib.flatten [
    ## Caenus Specific Imports ##
    ./hardware.nix
    ./config

    ## Additional Configs ##
    (lib.features [
      "acme"
    ])
  ];

  networking = {
    enableIPv6 = false;
    firewall = {
      allowedTCPPorts = [
        22 # SSH
        80 # HTTP (Pangolin/Traefik)
        222 # Forgejo SSH
        443 # HTTPS (Pangolin/Traefik)
        2333 # Rathole
        25565 # Minecraft
      ];
      allowedUDPPorts = [
        21820 # Client tunnels
        51820 # WireGuard OLM
        51821 # WireGuard VPN
      ];
    };
  };

  ## System-wide packages ##
  programs.nix-ld.enable = true;

  # QEMU VPS: no physical GPUs, Wi-Fi, or Bluetooth needing linux-firmware blobs.
  hardware.enableAllFirmware = false;

  # VPS with limited kernel permissions; disable sandboxing
  nix.settings.sandbox = false;

  # Keep Nix build scratch space on the 150 GB /storage volume instead of /.
  systemd.tmpfiles.rules = [
    "d /storage/tmp 1777 root root -"
  ];
  systemd.services.nix-daemon.environment.TMPDIR = "/storage/tmp";

  # https://wiki.nixos.org/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "24.11";
}
