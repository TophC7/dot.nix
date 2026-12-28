{
  config,
  inputs,
  secrets,
  lib,
  pkgs,
  host,
  hosts,
  ...
}:
let
  machines = import ./_machines.nix {
    inherit
      lib
      secrets
      host
      hosts
      ;
  };
  # tmpfiles reads the argument as one line with C escapes.
  identity = lib.replaceStrings [ "\\" "\n" ] [ "\\\\" "\\n" ] machines.self.key;
in
{
  imports = [ ./_settings.nix ];

  programs.fish.shellAbbrs.axo = "axome-cli";

  programs.axome = {
    # Set outright: wins over axome/server's settings-only default on a host with both.
    # Unwrapped: the module installs the service itself, which the bundled `axome` duplicates.
    package = inputs.axome.packages.${host.system}.axome-desktop-unwrapped;
    cli.enable = true;
    # Other machines may open this one; nixos.nix opens the port.
    service = {
      network = true;
      inherit (machines) authorizedKeys;
    };
    settings = {
      axo.browser.executablePath = lib.getExe pkgs.helium;
      window = {
        theme = "dark";
        background = "tidal-stipple";
        backgroundOpacity = 100;
        showSubscriptionsApplet = true;
        subscriptionsWarnAt = 80;
        subscriptionsPinnedLimits."" = {
          providerId = "agy";
          limitId = "gemini-5h";
        };
      };
    };
  };

  # CLI display preferences. Copied, not linked: `/theme` and the other toggles rewrite
  # cli.json, so a store link would make them fail silently. Nix overwrites it only when
  # this source changes, like axome's settings_source -> settings.jsonc.
  xdg.configFile."axome/cli_source" = {
    text = builtins.toJSON {
      theme = "axome";
      show_images = true;
      folder_colors = true;
    };
    onChange = ''
      ${pkgs.coreutils}/bin/install -m 644 ${config.xdg.configHome}/axome/cli_source ${config.xdg.configHome}/axome/cli.json
    '';
  };

  # This machine's identity. Written, not linked: axome, like ssh, refuses keys other
  # users can read. `f+` rewrites content and mode on every activation and login.
  systemd.user.tmpfiles.rules = [
    "f+ ${config.xdg.configHome}/axome/server.pem 0600 - - - ${identity}"
  ];
}
