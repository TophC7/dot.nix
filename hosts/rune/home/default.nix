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
    inputs.spotifast.packages.${host.system}.default
    gpu-screen-recorder-gtk
    moonlight-qt
    vlc
    v4l-utils

    ## Social ##
    telegram-desktop
    vesktop

    ## Tools ##
    remmina
    solaar

    ## Agents ##
    inputs.llm-agents.packages.${host.system}.t3code
    inputs.llm-agents.packages.${host.system}.t3code-desktop

    # Web Dev
    gh
  ];
}
