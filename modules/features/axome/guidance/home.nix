{ inputs, host, ... }:
let
  guidance = inputs.axophyte.packages.${host.system}.axome;
in
{
  xdg.configFile = {
    "axome/axo/agents/axophyte.md".source = "${guidance}/agents/axophyte.md";
    "axome/axo/prompts/WORK.md".source = "${guidance}/prompts/WORK.md";
    "axome/axo/prompts/PROSE.md".source = "${guidance}/prompts/PROSE.md";
    # Authored extension: triage_findings plus the workflow agents, modes and skills.
    "axome/axo/extensions/axophyte".source = "${guidance}/extension";
  };
}
