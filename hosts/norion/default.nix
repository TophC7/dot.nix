###############################################################
#
#  Norion - Compute Server
#  NixOS running on Framework Desktop
#  AMD Ryzen AI Max+ PRO 495 (16C/32T) w/ Radeon 8065S, 192GB RAM
#
###############################################################

{
  inputs,
  lib,
  ...
}:
{
  imports = lib.flatten [
    ## Norion Specific Imports ##
    ./hardware.nix
    ./config

    ## Hardware ##
    inputs.hardware.nixosModules.framework-desktop-amd-ai-max-300-series

    ## Additional Configs ##
    (lib.features [
      "agents"
      "agents/agy"
      "agents/axome/server"
      "docker"
      "pangolin/newt"
      "pangolin/newt-host"
    ])
  ];

  networking = {
    enableIPv6 = false;
  };

  # Framework Desktop BIOS/EC firmware updates
  services.fwupd.enable = true;

  ## System-wide packages ##
  programs.nix-ld.enable = true;

  # https://wiki.nixos.org/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "25.11";
}
