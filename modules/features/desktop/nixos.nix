# Common desktop host stack.
{ host, lib, ... }:
let
  desktops = {
    gnome = [
      ./gnome
      ./shared
    ];
    niri = [
      ./mandara
      ./niri
      ./shared
    ];
  };
in
{
  imports = lib.features (
    [
      "audio"
      "ddcutil"
      ./nautilus
    ]
    ++ desktops.${host.desktop}
  );
}
