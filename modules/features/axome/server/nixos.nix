{
  inputs,
  secrets,
  lib,
  host,
  ...
}:
let
  axome = secrets.service.sworm;
  numesKey = secrets.service.models.NUMES_API_KEY or "";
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
    authorizedKeys = lib.mapAttrsToList (name: client: "${client.fingerprint} ${name}") axome.clients;
    web = {
      enable = true;
      openFirewall = true;
      listen = "0.0.0.0:7421";
    };
  };

  # models.jsonc reads `$NUMES_API_KEY`; a system service doesn't get the session
  # variables the agents feature exports, so pass it here.
  systemd.services.axome-server.environment = lib.mkIf (numesKey != "") {
    NUMES_API_KEY = numesKey;
  };

  # Copied, not linked: axome, like ssh, refuses keys other users can read.
  environment.etc."axome/server.pem" = {
    text = axome.server.key;
    mode = "0600";
    user = host.user.name;
  };
}
