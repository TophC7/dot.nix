# llama-server on Zebes (router mode; presets in hosts/zebes/config/llama-models.nix).
# Harness-neutral facts; each harness maps them into its own provider schema.
#
# All models cap output at 32k and take images unless `vision = false` (no mmproj
# in the preset). `efforts` lists, lowest first, the levels the model's template
# accepts via chat_template_kwargs.reasoning_effort (anything else raises;
# enable_thinking = false really turns thinking off); harnesses default to the
# middle one. Models without `efforts` always think and expose no effort control.
hosts: rec {
  defaultModel = "qwen4-35b-abliterated";
  baseUrl = "http://${hosts.zebes.ip}:11434/v1";
  maxTokens = 32768;
  models = [
    {
      id = defaultModel;
      name = "Qwen4";
      contextWindow = 262144;
      vision = false;
      efforts = [
        "low"
        "high"
        "xhigh"
      ];
    }
    {
      id = "qwen4-35b-abliterated-iq3";
      name = "Qwen4/IQ3";
      contextWindow = 131072;
      vision = false;
      efforts = [
        "low"
        "high"
        "xhigh"
      ];
    }
  ];
}
