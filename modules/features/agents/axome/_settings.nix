# Axome settings every host shares: desktops (axome) and the server (axome/server).
# Both features import this by path, so a host running both gets it once and one merged
# settings.jsonc, which the desktop app and the server both read.
{
  inputs,
  lib,
  secrets,
  host,
  hosts,
  ...
}:
let
  norion = import ../_norion-models.nix hosts;
  axomeMachines = import ./_machines.nix {
    inherit
      lib
      secrets
      host
      hosts
      ;
  };
in
{
  imports = [
    inputs.axome.homeManagerModules.default
    ./_axophyte.nix
    ./_models.nix
  ];

  programs.axome.settings = {
    inherit (axomeMachines) machines;
    axo = {
      defaultAgent = "axophyte";
      # Linked by _axophyte.nix.
      extensions = [ { id = "axophyte"; } ];
      # Project extensions live in each repo's .axome/axo/extensions.
      projectExtensions."/repo/rust/Axome" = [ { id = "bun-only"; } ];
      webSearch.providers = [
        "agy"
        "parallel"
      ];
      agy.enabled = true;
      docs.retentionDays = 60;
      defaultModel = "agy/gemini-4-neon:medium";
      modelRoles = {
        reason = "agy/gemini-4-neon:high";
        conduct = "agy/gemini-4-neon:high";
        work = "agy/gemini-helium:high";
        dash = "agy/gemini-helium:high";
        memory = "norion/${norion.defaultModel}:low";
      };
      pi = {
        enabled = true;
        credentials = "separate";
      };
      modelPolicy = {
        block = [
          "google"
          "deepseek/deepseek-v4-pro"
          "deepseek/deepseek-v4-flash"
          "pi-google-ai-ultra/gemini-4-hydrogen"
          "agy/gemini-4-hydrogen"
          "pi-google-ai-ultra/gemini-3.5-flash-lite"
        ];
        rules.providers.pi-openrouter.allow = [ "openrouter/free" ];
      };
    };
    memory = {
      enabled = true;
      semantic = true;
      bank = "main";
      exclude = false;
      # On nimbus's /fast (NFS elsewhere), so every host shares one bank.
      banks.main.path = "/fast/memory";
      capture = {
        compaction = true;
        close = true;
      };
    };
    predict = {
      enabled = true;
      model = true;
      nextWords = 2;
      nextWordThreshold = 0.15;
    };
  };
}
