# Axome settings every host shares: desktops (axome) and the server (axome/server).
# Both features import this by path, so a host running both gets it once and one merged
# settings.jsonc, which the desktop app and the server both read.
{ inputs, ... }:
{
  imports = [
    inputs.axome.homeManagerModules.default
  ];

  programs.axome.settings = {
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
      modelRoles = {
        default = "anthropic-auth/claude-opus-5-5:medium:standard";
        reason = "anthropic-auth/claude-fable-5-2:medium:standard";
        work = "anthropic-auth/claude-opus-5-5:medium:standard";
        dash = "openai-codex/gpt-6.2-sol:low:fast";
        memory = "openai-codex/gpt-6.1-terra:low:standard";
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
