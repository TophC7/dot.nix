{
  inputs,
  secrets,
  ...
}:
{
  imports = [
    inputs.axome.nixosModules.axome-share
  ];

  environment.etc."axome-share/relay-token" = {
    text = secrets.service.irohRelay.token;
    mode = "0600";
    user = "axome-share";
    group = "axome-share";
  };

  services.axome-share = {
    enable = true;
    dataDir = "/storage/axome-share";
    baseDomain = "share.axome.foo";
    listen = "0.0.0.0:7424";
    openFirewall = true;
    advertiseAddress = "relay.axome.foo:7424";
    relays = [
      {
        url = "https://relay.axome.foo:8443";
        tokenFile = "/etc/axome-share/relay-token";
      }
    ];
    follow = {
      id = secrets.service.Axome.nimbus.id;
      name = "nimbus";
      # Reaches nimbus through the relay above (tokenFile inherited by URL).
      relays = [
        {
          url = "https://relay.axome.foo:8443";
        }
      ];
    };
    http = {
      listen = "127.0.0.1:7425";
      trustedProxies = [
        "127.0.0.1/8"
        "::1/128"
      ];
    };
    limits.maxTotalBytes = 25 * 1024 * 1024 * 1024; # 25 GiB
  };
}
