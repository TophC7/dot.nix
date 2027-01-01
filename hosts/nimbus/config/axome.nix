{
  host,
  hosts,
  lib,
  secrets,
  ...
}:
let
  machines = import ../../../modules/features/agents/axome/_machines.nix {
    inherit
      lib
      secrets
      host
      hosts
      ;
  };
in
{
  # Nimbus is the Axome fleet coordinator: distributes the shared machine list,
  # the caenus iroh relay, and the caenus axome-share host to joined members.
  services.axome-server = {
    coordinator = {
      enable = true;
      inherit (machines) members;
    };
    relays = [
      {
        url = "https://relay.axome.foo:8443";
        tokenFile = "/etc/axome/relay-token";
      }
    ];
    shareHosts.caenus = {
      id = "fe77ce77717684d606a042dccce2bd3386c2b04b6dec693f6595d748021ea634";
      baseDomain = "share.axome.foo";
      addresses = [ "relay.axome.foo:7424" ];
    };
  };

  environment.etc."axome/relay-token" = {
    text = secrets.service.irohRelay.token;
    mode = "0600";
    user = host.user.name;
  };
}
