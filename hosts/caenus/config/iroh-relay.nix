{
  lib,
  pkgs,
  secrets,
  ...
}:
{
  users.groups.iroh-relay = { };
  users.users.iroh-relay = {
    isSystemUser = true;
    group = "iroh-relay";
  };

  # Reuse the *.axome.foo wildcard cert from modules/features/acme for relay.axome.foo.
  security.acme.certs."axome.foo" = {
    group = "iroh-relay";
    reloadServices = [ "iroh-relay.service" ];
  };

  environment.etc."iroh-relay/relay.toml" = {
    mode = "0600";
    user = "iroh-relay";
    group = "iroh-relay";
    text = ''
      http_bind_addr = "127.0.0.1:8080"
      enable_quic_addr_discovery = true
      access.shared_token = ["${secrets.service.irohRelay.token}"]

      [tls]
      https_bind_addr = "0.0.0.0:8443"
      quic_bind_addr = "0.0.0.0:7842"
      cert_mode = "Manual"
      manual_cert_path = "/var/lib/acme/axome.foo/fullchain.pem"
      manual_key_path = "/var/lib/acme/axome.foo/key.pem"
    '';
  };

  systemd.services.iroh-relay = {
    description = "Iroh public relay for Axome";
    wantedBy = [ "multi-user.target" ];
    after = [
      "network-online.target"
      "acme-finished-axome.foo.target"
    ];
    wants = [
      "network-online.target"
      "acme-axome.foo.service"
    ];
    serviceConfig = {
      User = "iroh-relay";
      Group = "iroh-relay";
      ExecStart = "${lib.getExe pkgs.iroh-relay} --config-path /etc/iroh-relay/relay.toml";
      Restart = "on-failure";
      RestartSec = "5s";
      ProtectSystem = "strict";
      ProtectHome = true;
      NoNewPrivileges = true;
      PrivateTmp = true;
      PrivateDevices = true;
    };
  };

  networking.firewall = {
    allowedTCPPorts = [ 8443 ]; # iroh-relay HTTPS
    allowedUDPPorts = [ 7842 ]; # iroh-relay QUIC address discovery
  };
}
