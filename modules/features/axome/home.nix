{
  config,
  inputs,
  secrets,
  lib,
  pkgs,
  host,
  ...
}:
let
  axome = secrets.service.sworm;
  address = axome.address or "10.2.2.2:7420";
  # tmpfiles reads the argument as one line with C escapes.
  clientKey = lib.replaceStrings [ "\\" "\n" ] [ "\\\\" "\\n" ] axome.clients.${host.hostName}.key;
in
{
  imports = [ ./_settings.nix ];

  programs.axome = {
    # Set outright: wins over axome/server's settings-only default on a host with both.
    package = inputs.axome.packages.${host.system}.axome;
    settings = {
      axo.browser.executablePath = lib.getExe pkgs.helium;
      window = {
        externalFileOpenMode = "preferFolder";
        externalFolderOpenMode = "newWindow";
        theme = "system";
      };
      remotes = {
        nimbus = {
          inherit address;
          inherit (axome.server) fingerprint;
        };
      };
    };
  };

  # Written, not linked: axome, like ssh, refuses keys other users can read.
  # `f+` rewrites content and mode on every activation and login.
  systemd.user.tmpfiles.rules = [
    "f+ ${config.xdg.configHome}/axome/client.pem 0600 - - - ${clientKey}"
  ];
}
