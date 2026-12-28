# Mandara user session integration.
# Leave programs.mandara.settings unset so Mandara Studio keeps full write
# access to ~/.config/mandara/config.toml.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
in
{
  imports = [ inputs.mandara.homeModules.default ] ++ lib.fs.scanPaths ./home;

  programs.mandara = {
    enable = lib.mkDefault true;
    package = lib.mkDefault inputs.mandara.packages.${system}.default;
    systemd.enable = lib.mkDefault true;
  };

  # Let Mandara write its own generated Niri drop-in (rules, binds, colors)
  # without touching Home Manager's read-only config.kdl.
  wayland.windowManager.niri.extraConfig = ''
    include optional=true "${config.home.homeDirectory}/.config/mandara/generated/niri.kdl"
  '';

  # Mandara's Ghostty theme hook writes ~/.config/ghostty/themes/noctalia and
  # skips editing the read-only Home Manager config when `theme = noctalia` is set.
  programs.ghostty.settings.theme = lib.mkDefault "noctalia";
}
