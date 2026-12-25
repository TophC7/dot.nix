{
  host,
  lib,
  pkgs,
  ...
}:

{
  # Disable NetworkManager and default DHCP
  networking = {
    networkmanager.enable = lib.mkForce false;
    useDHCP = false;
    nftables.enable = true; # Replaces iptables

    firewall = {
      allowedTCPPorts = [
        53 # DNS
        80 # HTTP
        222 # Forgejo SSH
        443 # HTTPS
        853 # DNS over TLS
      ];
      allowedUDPPorts = [
        53 # DNS
        66 # DHCP
        67 # DHCP
      ];
    };

    # Set hostname (from host spec)
    hostName = host.hostName;

    # Enable IPv6
    enableIPv6 = true;

    # Define network interfaces
    interfaces = {
      ## Ethernet WAN ##
      enp1s0 = {
        useDHCP = true;
      };

      ## RUNE ## (10.4.4.0/24)
      enp2s0 = {
        ipv4.addresses = [
          {
            address = "10.4.4.1";
            prefixLength = 24;
          }
        ];
        ipv6.addresses = [
          {
            address = "fd30:3484:4f32:4::1";
            prefixLength = 64;
          }
        ];
      };

      ## ZEBES ## (10.3.3.0/24)
      enp3s0 = {
        ipv4.addresses = [
          {
            address = "10.3.3.1";
            prefixLength = 24;
          }
        ];
        ipv6.addresses = [
          {
            address = "fd30:3484:4f32:3::1";
            prefixLength = 64;
          }
        ];
      };

      ## NIMBUS ## (10.2.2.0/24)
      enp4s0 = {
        ipv4.addresses = [
          {
            address = "10.2.2.1";
            prefixLength = 24;
          }
        ];
        ipv6.addresses = [
          {
            address = "fd30:3484:4f32:2::1";
            prefixLength = 64;
          }
        ];
      };

      ## NORION ## (10.5.5.0/24) - USB NIC
      enp0s13f0u1 = {
        ipv4.addresses = [
          {
            address = "10.5.5.1";
            prefixLength = 24;
          }
        ];
        ipv6.addresses = [
          {
            address = "fd30:3484:4f32:5::1";
            prefixLength = 64;
          }
        ];
      };
    };

    # DNS servers for the router itself
    # Will use local AdGuard once it's running
    nameservers = [
      "127.0.0.1"
      "::1"
      "1.1.1.1" # Fallback
      "1.0.0.1" # Fallback
    ];

    # Search domains
    search = [ "ryot.local" ];

    # Enable DHCP client for WAN interfaces (override global setting)
    dhcpcd.enable = lib.mkForce true;
  };

  # Pin the Realtek USB NIC by MAC so USB bus/port enumeration changes won't rename it
  systemd.network.links."10-usb-norion" = {
    matchConfig.MACAddress = "00:e0:4c:4d:69:90";
    linkConfig.Name = "enp0s13f0u1";
  };

  # Additional network tools
  environment.systemPackages = with pkgs; [
    dnslookup
    dnsmasq
    dnsutils
    ethtool
    inetutils
    iperf3
    mtr
    nmap
    speedtest-go
    tcpdump
    traceroute
  ];
}
