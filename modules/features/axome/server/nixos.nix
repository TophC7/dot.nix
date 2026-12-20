{
  inputs,
  secrets,
  lib,
  host,
  hosts,
  ...
}:
let
  machines = import ../_machines.nix {
    inherit
      lib
      secrets
      host
      hosts
      ;
  };
in
{
  # The server reads the user's Axome config like the desktop app; home.nix writes settings.jsonc.
  imports = [
    inputs.axome.nixosModules.axome-server
  ]
  ++ lib.features [
    "axome/guidance"
    "axome/models"
  ];

  services.axome-server = {
    enable = true;
    user = host.user.name;
    openFirewall = true;
    listen = "0.0.0.0:7420";
    identityFile = "/etc/axome/server.pem";
    inherit (machines) authorizedKeys;
    web = {
      enable = true;
      openFirewall = true;
      listen = "0.0.0.0:7421";
      # The page answers only to localhost and the origins listed here.
      allowedOrigins = [ "https://axome.ryot.foo" ];
    };
  };

  # Copied, not linked: axome, like ssh, refuses keys other users can read.
  environment.etc."axome/server.pem" = {
    text = machines.self.key;
    mode = "0600";
    user = host.user.name;
  };
}
