{ secrets, ... }:
{
  services.rathole = {
    enable = true;
    role = "server";
    settings = {
      server = {
        bind_addr = "0.0.0.0:2333"; # Rathole control port

        # Default token for all services (can be overridden per service)
        default_token = secrets.service.rathole.token;

        # Heartbeat configuration (server only supports heartbeat_interval)
        heartbeat_interval = 10;
      };

      # Service definitions (TCP and UDP)
      server.services = {
        # TCP Services (migrated from FRP)
        "pangolin-http" = {
          bind_addr = "0.0.0.0:80";
          type = "tcp";
        };

        # Traefik owns 0.0.0.0:443 to SNI-split *.share.axome.foo locally
        # and TLS-passthrough everything else to rathole here.
        "pangolin-https" = {
          bind_addr = "127.0.0.1:10443";
          type = "tcp";
        };

        "pangolin-ssh" = {
          bind_addr = "0.0.0.0:222";
          type = "tcp";
        };

        "pangolin-minecraft" = {
          bind_addr = "0.0.0.0:25565";
          type = "tcp";
        };

        # UDP Services
        "hytale" = {
          bind_addr = "0.0.0.0:5520";
          type = "udp";
        };

        "enshrouded" = {
          bind_addr = "0.0.0.0:15637";
          type = "udp";
        };

        "pangolin-tunnels" = {
          bind_addr = "0.0.0.0:21820";
          type = "udp";
        };

        "pangolin-wireguard-olm" = {
          bind_addr = "0.0.0.0:51820";
          type = "udp";
        };

        "wireguard-vpn" = {
          bind_addr = "0.0.0.0:51821";
          type = "udp";
        };
      };
    };
  };

  networking.firewall.allowedTCPPorts = [
    2333 # Rathole control port
  ];

  networking.firewall.allowedUDPPorts = [
    5520 # Hytale
    15637 # Enshrouded
  ];
}
