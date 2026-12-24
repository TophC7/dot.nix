_: {
  # The desktop's Axome service accepts other machines (home.nix) on its default port.
  networking.firewall.allowedUDPPorts = [ 7420 ];
}
