{
  pkgs,
  secrets,
  ...
}:
let
  cloudflareEnvFile = pkgs.writeText "cloudflare.env" ''
    CLOUDFLARE_DNS_API_TOKEN=${secrets.service.cloudflare.token}
  '';
in
{
  environment.systemPackages = [ pkgs.lego ];

  security.acme = {
    acceptTerms = true;
    defaults = {
      email = "chris@toph.cc";
      dnsProvider = "cloudflare"; # Use Cloudflare's DNS
      environmentFile = cloudflareEnvFile;
      enableDebugLogs = true;
      extraLegoFlags = [
        "--dns.resolvers=1.1.1.1:53,8.8.8.8:53"
        # lego v5 flag names
        "--dns.propagation.wait=60s" # Skip propagation checks, just wait 60 seconds
        "--dns.timeout=60"
        "--http-timeout=60"
      ];
    };
    certs = {
      "axognosis.dev" = {
        extraDomainNames = [ "*.axognosis.dev" ];
      };

      "axome.foo" = {
        extraDomainNames = [ "*.axome.foo" ];
      };

      "kwahson.xyz" = {
        extraDomainNames = [ "*.kwahson.xyz" ];
      };

      "toph.cc" = {
        extraDomainNames = [ "*.toph.cc" ];
      };

      "ryot.foo" = {
        extraDomainNames = [ "*.ryot.foo" ];
      };
    };
  };
}
