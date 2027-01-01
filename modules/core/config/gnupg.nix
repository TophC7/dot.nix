{
  host,
  pkgs,
  ...
}:
{
  # GnuPG
  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = if host.desktop != null then pkgs.pinentry-gnome3 else pkgs.pinentry-curses;
  };
  services.pcscd.enable = host.desktop != null;
}
