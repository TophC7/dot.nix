{
  inputs,
  host,
  lib,
  ...
}:
let
  generic = inputs.axophyte.packages.${host.system}.generic;
in
{
  home.packages = [
    inputs.llm-agents.packages.${host.system}.codex
  ]
  ++ lib.optional (host.desktop != null) inputs.llm-agents.packages.${host.system}.chatgpt;

  home.file = {
    ".codex/AGENTS.md".source = "${generic}/AGENTS.md";
    ".codex/skills" = {
      source = "${generic}/skills";
      recursive = true;
    };
  };
}
