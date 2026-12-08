# llama-server on Zebes (router mode; presets in hosts/zebes/config/llama-models.nix).
# Harness-neutral facts; each harness maps them into its own provider schema.
#
# All models cap output at 32k and take images unless `vision = false` (no mmproj
# in the preset). `efforts` lists, lowest first, the levels the model's template
# accepts via chat_template_kwargs.reasoning_effort (anything else raises;
# enable_thinking = false really turns thinking off); harnesses default to the
# middle one. Models without `efforts` always think and expose no effort control.
hosts: {
  baseUrl = "http://${hosts.zebes.ip}:11434/v1";
  maxTokens = 32768;
  models = [
    {
      id = "qwen3.8-27b";
      name = "Qwen3.8/27B";
      contextWindow = 65536;
      efforts = [
        "low"
        "medium"
        "xhigh"
      ];
    }
    {
      id = "qwen3.8-27b-abliterated";
      name = "Qwen3.8/27B Abliterated";
      contextWindow = 65536;
      efforts = [
        "low"
        "medium"
        "xhigh"
      ];
    }
    {
      id = "qwen3.8-27b-abliterated-saluki";
      name = "Qwen3.8/27B Abliterated Saluki";
      contextWindow = 131072;
      efforts = [
        "low"
        "medium"
        "xhigh"
      ];
    }
    {
      id = "qwen4-35b-abliterated";
      name = "Qwen4/35B-A3B Abliterated";
      contextWindow = 65536;
      vision = false;
      efforts = [
        "low"
        "high"
        "xhigh"
      ];
    }
    {
      id = "qwen4-35b-abliterated-iq3";
      name = "Qwen4/35B-A3B Abliterated IQ3";
      contextWindow = 65536;
      vision = false;
      efforts = [
        "low"
        "high"
        "xhigh"
      ];
    }
    {
      id = "qwopus3.5-9b-coder";
      name = "Qwopus3.5/9B Coder";
      contextWindow = 131072;
    }
    {
      id = "qwen3.5-9b-sushi-coder-rl";
      name = "Qwen3.5/Sushi Coder";
      contextWindow = 131072;
    }
  ];
}
