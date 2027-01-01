{ config, ... }:
{
  # *.axome.foo only covers one subdomain level; <slug>.share.axome.foo needs its own wildcard cert.
  security.acme.certs."share.axome.foo" = {
    extraDomainNames = [ "*.share.axome.foo" ];
    group = config.services.traefik.group;
    reloadServices = [ "traefik.service" ];
  };

  services.traefik = {
    enable = true;

    staticConfigOptions = {
      entryPoints = {
        websecure = {
          address = ":443";
        };
        # Loopback TLS terminator for *.share.axome.foo; receives PROXY protocol v2
        # from the SNI router on :443 so axome-share sees real visitor IPs.
        share-tls = {
          address = "127.0.0.1:7443";
          proxyProtocol.trustedIPs = [ "127.0.0.1/32" ];
        };
      };
    };

    dynamicConfigOptions = {
      tls.certificates = [
        {
          certFile = "/var/lib/acme/share.axome.foo/fullchain.pem";
          keyFile = "/var/lib/acme/share.axome.foo/key.pem";
        }
      ];

      tcp = {
        routers = {
          axome-share-sni = {
            entryPoints = [ "websecure" ];
            rule = "HostSNIRegexp(`^[^.]+\\.share\\.axome\\.foo$`)";
            priority = 100;
            tls.passthrough = true;
            service = "axome-share-tls-local";
          };
          pangolin-passthrough = {
            entryPoints = [ "websecure" ];
            rule = "HostSNI(`*`)";
            priority = 1;
            tls.passthrough = true;
            service = "rathole-https";
          };
        };

        services = {
          axome-share-tls-local.loadBalancer = {
            proxyProtocol.version = 2;
            servers = [ { address = "127.0.0.1:7443"; } ];
          };
          rathole-https.loadBalancer = {
            servers = [ { address = "127.0.0.1:10443"; } ];
          };
        };
      };

      http = {
        routers.axome-share = {
          entryPoints = [ "share-tls" ];
          rule = "HostRegexp(`^[^.]+\\.share\\.axome\\.foo$`)";
          tls = { };
          service = "axome-share";
        };

        services.axome-share.loadBalancer = {
          passHostHeader = true;
          servers = [ { url = "http://127.0.0.1:7425"; } ];
        };
      };
    };
  };

  systemd.services.traefik = {
    after = [ "acme-finished-share.axome.foo.target" ];
    wants = [ "acme-share.axome.foo.service" ];
  };
}
