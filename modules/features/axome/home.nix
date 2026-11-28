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
  imports = [
    inputs.axome.homeManagerModules.default
  ];

  programs.axome = {
    enable = true;
    settings = {
      axo = {
        defaultAgent = "axophyte";
        # Linked by axome/guidance.
        extensions = [ { id = "axophyte"; } ];
        # Project extensions live in each repo's .axome/axo/extensions.
        projectExtensions."/repo/rust/Axome" = [ { id = "bun-only"; } ];
        webSearch.providers = [
          "openai-codex"
          "anthropic"
          "parallel"
        ];
        docs.retentionDays = 60;
        browser.executablePath = lib.getExe pkgs.helium;
        modelRoles = {
          default = "anthropic-subscription/claude-opus-5-5:medium:standard";
          reason = "anthropic-subscription/claude-fable-5-2:medium:standard";
          work = "openai-codex/gpt-6.2-astra:medium:standard";
          dash = "openai-codex/gpt-6.1-terra:high:fast";
          memory = "openai-codex/gpt-6.1-terra:low:standard";
        };
      };
      memory = {
        enabled = true;
        semantic = true;
        bank = "main";
        exclude = false;
        banks = { };
        capture = {
          compaction = true;
          close = true;
        };
      };
      window = {
        externalFileOpenMode = "preferFolder";
        externalFolderOpenMode = "newWindow";
        tabBeamPosition = "bottom";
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
