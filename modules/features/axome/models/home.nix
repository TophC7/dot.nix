# Custom providers for Axome's native chats (axo `models.jsonc`): Zebes PolyStrata.
# Linked, not copied: Axome only reads this file and reloads it when it changes.
{ hosts, lib, ... }:
let
  zebes = import ../../axophyte/_zebes-models.nix hosts;

  # axo sends a level's mapped value, or its own name when unmapped; `null` drops the level.
  # Effort models keep only the levels their template takes; `off` disables thinking.
  effortLevels =
    efforts:
    lib.genAttrs [ "minimal" "low" "medium" "high" "xhigh" "max" ] (
      level: if lib.elem level efforts then level else null
    );
  # Always-thinking models: `medium` is the only level, and nothing is sent for it.
  fixedLevels = {
    off = null;
    minimal = null;
    low = null;
    high = null;
    xhigh = null;
    max = null;
  };

  model =
    m:
    {
      inherit (m) id name contextWindow;
      inherit (zebes) maxTokens;
      reasoning = true;
      input = [ "text" ] ++ lib.optional (m.vision or true) "image";
      cost = {
        input = 0;
        output = 0;
        cacheRead = 0;
        cacheWrite = 0;
      };
      thinkingLevelMap = if m ? efforts then effortLevels m.efforts else fixedLevels;
      compat.thinkingFormat = "chat-template";
    }
    // lib.optionalAttrs (m ? efforts) {
      compat = {
        thinkingFormat = "chat-template";
        chatTemplateKwargs = {
          enable_thinking."$var" = "thinking.enabled";
          reasoning_effort = {
            "$var" = "thinking.effort";
            omitWhenOff = true;
          };
          preserve_thinking = true;
        };
      };
    };
in
{
  # force: replaces the empty file Axome creates on first start.
  xdg.configFile."axome/models.jsonc".force = true;
  xdg.configFile."axome/models.jsonc".text = builtins.toJSON {
    providers.zebes = {
      api = "openai-completions";
      inherit (zebes) baseUrl;
      # PolyStrata serves unauthenticated; custom providers need no key.
      compat = {
        supportsDeveloperRole = false;
        supportsReasoningEffort = false;
        maxTokensField = "max_tokens";
      };
      models = map model zebes.models;
    };
  };
}
