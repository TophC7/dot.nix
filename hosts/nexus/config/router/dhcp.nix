{
  host,
  hosts,
  lib,
  ...
}:
let
  domain = "ryot.local";

  # Interfaces dnsmasq serves (besides loopback); one per network nexus routes
  lanInterfaces = [
    "enp2s0" # RUNE
    "enp3s0" # ZEBES
    "enp4s0" # NIMBUS
    "enp0s13f0u1" # NORION (USB NIC)
    "wg-vpn" # WireGuard VPN interface
  ];

  # Nexus answers with its address on whichever network asked (see localise-queries)
  nexusNames = lib.concatMap (iface: [
    "${host.hostName},${iface}/4"
    "${host.hostName}.${domain},${iface}/4"
  ]) lanInterfaces;

  # Every other host with a static LAN IP gets a name, whether or not it holds a DHCP lease
  hostRecords = lib.mapAttrsToList (name: spec: "${name},${name}.${domain},${spec.ip}") (
    lib.filterAttrs (name: spec: name != host.hostName && (spec.ip or null) != null) hosts
  );
in
{
  # DNSMasq for DHCP and DNS
  services.dnsmasq = {
    enable = true;
    alwaysKeepRunning = true;

    settings = {
      # General settings
      domain-needed = true;
      bogus-priv = true;
      no-resolv = true;

      # Don't serve nexus's /etc/hosts: it maps the hostname to 127.0.0.2,
      # which sends every client back to itself
      no-hosts = true;

      # Local domain
      local = "/${domain}/";
      inherit domain;
      expand-hosts = true;

      # Host names (nexus resolves to its IP on the asker's network)
      localise-queries = true;
      interface-name = nexusNames;
      host-record = hostRecords;

      # DNS settings
      cache-size = 1000;

      server = [
        "127.0.0.1#5453" # AdGuard on port 5453 - ONLY DNS server
        "/ryot.foo/127.0.0.1#5453" # Domain-specific forwarding
      ];

      # Listen on all internal interfaces + localhost
      interface = [ "lo" ] ++ lanInterfaces;

      # Bind to listed interfaces only, and track hotplug/late interfaces (USB NIC, WireGuard)
      bind-dynamic = true;

      # Also listen on VPN subnet
      listen-address = [
        "127.0.0.1" # Loopback
        "10.10.0.1" # VPN interface IP
      ];

      # DHCP ranges for each network
      dhcp-range = [
        # NORION network
        "10.5.5.100,10.5.5.250,12h"
        # RUNE network
        "10.4.4.100,10.4.4.250,12h"
        # ZEBES network
        "10.3.3.100,10.3.3.250,12h"
        # NIMBUS network
        "10.2.2.100,10.2.2.250,12h"
      ];

      # Static DHCP reservations
      dhcp-host = [
        # RUNE network hosts
        "10:FF:E0:2E:AD:64,10.4.4.4,rune"

        # ZEBES network hosts
        "A8:A1:59:E1:31:79,10.3.3.3,zebes"

        # NIMBUS network hosts
        "34:5A:60:58:1C:60,10.2.2.2,nimbus"
        "B0:4F:13:0F:AA:06,10.2.2.5,meowl"

        # NORION network hosts
        "9C:BF:0D:02:03:D8,10.5.5.5,norion"
      ];

      # Custom DNS entries
      address = [
        # AdGuard web UI
        "/adguard.ryot.foo/10.5.5.1" # NORION
        "/adguard.ryot.foo/10.4.4.1" # RUNE
        "/adguard.ryot.foo/10.3.3.1" # ZEBES
        "/adguard.ryot.foo/10.2.2.1" # NIMBUS
        "/adguard.ryot.foo/10.10.0.1" # VPN

        # Pangolin web UI
        "/pangolin.ryot.foo/10.5.5.1" # NORION
        "/pangolin.ryot.foo/10.4.4.1" # RUNE
        "/pangolin.ryot.foo/10.3.3.1" # ZEBES
        "/pangolin.ryot.foo/10.2.2.1" # NIMBUS
        "/pangolin.ryot.foo/10.10.0.1" # VPN

        # All *.ryot.foo domains via gerbil
        "/.ryot.foo/10.5.5.1" # NORION
        "/.ryot.foo/10.4.4.1" # RUNE
        "/.ryot.foo/10.3.3.1" # ZEBES
        "/.ryot.foo/10.2.2.1" # NIMBUS
        "/.ryot.foo/10.10.0.1" # VPN

        # Direct local host access
        "/gerbil.ryot.local/10.1.1.11"
        "/pangolin.ryot.local/10.1.1.10"
      ];

      # Disable DNSSEC validation (causes SERVFAIL issues)
      # Let AdGuard handle DNS security instead
      dnssec = false;

      # Logging
      log-queries = false; # Set to true for debugging
      log-dhcp = false; # Set to true for debugging
    };
  };

  # Ensure dnsmasq starts after network is ready
  systemd.services.dnsmasq = {
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];

    # Restart on failure
    serviceConfig = {
      Restart = "always";
      RestartSec = "5s";
    };
  };
}
