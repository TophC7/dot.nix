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
  zebes = import ../axophyte/_zebes-models.nix hosts;
  machines = import ./_machines.nix {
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
  ];

  programs.axome.settings = {
    inherit (machines) remotes;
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
      defaultModel = "anthropic-auth/claude-opus-5-5:medium";
      modelRoles = {
        reason = "anthropic-auth/claude-fable-5-2:medium:standard";
        work = "anthropic-auth/claude-opus-5-5:medium:standard";
        dash = "openai-codex/gpt-6.2-sol:low:fast";
        memory = "openai-codex/gpt-6.1-terra:low:standard";
        local = "zebes/${zebes.defaultModel}:high";
      };
      pi = {
        enabled = true;
        credentials = "separate";
      };
      modelPolicy = {
        block = [
          "google"
          "anthropic"
          "deepseek/deepseek-v4-pro"
          "deepseek/deepseek-v4-flash"
          "openai-codex/gpt-5.6-luna"
          "openai-codex/gpt-6-luna"
          "openai-codex/gpt-6-sol"
          "openai-codex/gpt-6-astra"
          "openai-codex/gpt-6.1-sol"
          "openai-codex/gpt-6.2-astra"
          "anthropic-auth/claude-fable-5"
          "anthropic-auth/claude-fable-5-1"
          "anthropic-auth/claude-haiku-4-5-20251001"
          "anthropic-auth/claude-opus-4-5-20251101"
          "anthropic-auth/claude-opus-4-6"
          "anthropic-auth/claude-opus-4-7"
          "anthropic-auth/claude-opus-4-8"
          "anthropic-auth/claude-opus-5"
          "anthropic-auth/claude-sonnet-4-6"
          "anthropic-auth/claude-sonnet-5"
        ];
        # Pi's OpenRouter provider: free models only.
        rules.providers.pi-openrouter.allow = [ ":free$" ];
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
  };
}
