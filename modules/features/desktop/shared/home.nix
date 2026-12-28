# Shared desktop Home Manager modules.
{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = [ inputs.mix-nix.homeManagerModules.monitors ] ++ lib.fs.scanPaths ./home;
  
  # Common desktop packages
  home.packages = with pkgs; [
    android-tools
    papirus-icon-theme
    scrcpy # android screen mirror
  ];

  home.pointerCursor = {
    enable = lib.mkDefault true;
    package = lib.mkDefault pkgs.bibata-cursors;
    name = lib.mkDefault "Bibata-Modern-Classic";
    size = lib.mkDefault 16;
  };
}
