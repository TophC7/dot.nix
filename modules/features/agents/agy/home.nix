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
    inputs.llm-agents.packages.${host.system}.antigravity-cli
  ]
  ++ lib.optional (host.desktop != null) inputs.llm-agents.packages.${host.system}.antigravity-hub;

  home.file = {
    ".gemini/GEMINI.md".source = "${generic}/AGENTS.md";
    ".gemini/antigravity/skills" = {
      source = "${generic}/skills";
      recursive = true;
    };
    ".gemini/antigravity-cli/skills" = {
      source = "${generic}/skills";
      recursive = true;
    };
  };
}
