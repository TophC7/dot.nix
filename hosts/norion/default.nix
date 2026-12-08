###############################################################
#
#  Norion- Psynk's Workstation laptop
#  NixOS running on Ryzen AI 9 HX PRO 370, 64GB RAM
#
###############################################################

{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = lib.flatten [
    ## Norion Specific Imports ##
    ./hardware.nix
    ./config

    ## Hardware ##
    inputs.hardware.nixosModules.lenovo-thinkpad-p14s-amd-gen6

    ## Additional Configs ##
    (lib.features [
      "audio"
      "bluetooth"
      "clamav"
      "ddcutil"
      "docker"
      "gaming"
      "kb"
      "nvtop"
      "plymouth"
      "solaar"
      "vpn"
      "chromium"
      "agents"
      "vscode"
      "xdg"
      "helium"
      "zen"
      "axome"
    ])
  ];

  networking = {
    enableIPv6 = false;
  };

  ## System-wide packages ##
  programs.nix-ld.enable = true;

  # https://wiki.nixos.org/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "25.11";
}

# mangohud gamemoderun PROTON_NO_ESYNC=1 PROTON_NO_FSYNC=1 %command% --nologo --waitforpreload
# alters
# gamemoderun mangohud %command% -windowed
