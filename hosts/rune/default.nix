###############################################################
#
#  Rune - Toph's Desktop
#  NixOS running on Ryzen 9 7900X3D , Radeon RX 9070 XT, 32GB RAM
#
###############################################################

{
  inputs,
  lib,
  pkgs,
  host,
  ...
}:
{
  imports = lib.flatten [
    ## Rune Specific Imports ##
    ./hardware.nix
    ./config

    ## Hardware ##
    inputs.hardware.nixosModules.common-cpu-amd
    inputs.hardware.nixosModules.common-gpu-amd
    inputs.hardware.nixosModules.common-pc-ssd

    ## Additional Configs ##
    (lib.features [
      "audio"
      "bluetooth"
      "color"
      "ddcutil"
      "docker"
      "gaming"
      "kb"
      "libvirt"
      "nvtop"
      "plymouth"
      "solaar"
      "waydroid"
      "chromium"
      "agents"
      "agents/agy"
      "agents/axome"
      "vscode"
      "xdg"
      "helium"
      "zen"
    ])
  ];

  play.switch2Controllers = {
    enable = true;
    user = host.user.name;
  };

  networking = {
    enableIPv6 = false;
  };

  ## System-wide packages ##
  programs.nix-ld.enable = true;

  # https://wiki.nixos.org/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "24.11";
}
