# Custom providers for Axome's native chats (axo `models.jsonc`): Norion Gufo.
# Linked, not copied: Axome only reads this file and reloads it when it changes.
{ hosts, lib, ... }:
let
  norion = import ../_norion-models.nix hosts;

  # axo sends a level's mapped value, or its own name when unmapped; `null` drops the level.
  # Effort models keep only the levels their template takes; `off` disables thinking.
  effortLevels =
    efforts:
    lib.genAttrs [ "minimal" "low" "medium" "high" "xhigh" "max" ] (
      level: if lib.elem level efforts then level else null
    );

  norionModel = m: {
    inherit (m) id name contextWindow;
    inherit (norion) maxTokens;
    reasoning = true;
    input = [ "text" ] ++ lib.optional (m.vision or true) "image";
    cost = {
      input = 0;
      output = 0;
      cacheRead = 0;
      cacheWrite = 0;
    };
    # Gufo maps NemoChonk-Nano's reasoning_effort directly (low / high / max); drop off/others.
    thinkingLevelMap = (effortLevels m.efforts) // {
      off = null;
    };
  };
in
{
  # force: replaces the empty file Axome creates on first start.
  xdg.configFile."axome/models.jsonc".force = true;
  xdg.configFile."axome/models.jsonc".text = builtins.toJSON {
    providers = {
      norion = {
        api = "openai-completions";
        inherit (norion) baseUrl;
        # Gufo serves unauthenticated on LAN; supports developer role & top-level reasoning_effort.
        compat = {
          supportsDeveloperRole = true;
          supportsReasoningEffort = true;
          maxTokensField = "max_tokens";
        };
        models = map norionModel norion.models;
      };
    };
  };
}
