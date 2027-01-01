{
  lib,
  host,
  pkgs,
  inputs,
  ...
}:
{
  ## Rune Specific Imports ##
  imports = lib.fs.scanPaths ./.;

  services.easyeffects = {
    enable = true;
  };

  programs.ghostty = {
    settings = {
      adjust-cell-height = 1;
    };
  };

  ## Packages with no needed configs ##
  home.packages = with pkgs; [
    inputs.bedrock-on-linux.packages.${host.system}.default

    ## Media ##
    ffmpeg_8-full
    spotify
    spotifast
    gpu-screen-recorder-gtk
    moonlight-qt
    vlc
    v4l-utils

    ## Social ##
    telegram-desktop
    vesktop

    ## Tools ##
    maia
    remmina
    solaar
    texplorer

    # Web Dev
    gh
  ];
}
