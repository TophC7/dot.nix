{ lib, ... }:
{
  imports = [ ../_settings.nix ];

  programs.axome = {
    # Settings only; the server binary comes from nixos.nix. A desktop on the same host sets the app.
    package = lib.mkDefault null;
    settings.predict = {
      model = true;
      nextWords = 2;
      nextWordThreshold = 0.15;
    };
  };
}
