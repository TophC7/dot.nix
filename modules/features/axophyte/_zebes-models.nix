# PolyStrata on Zebes (hosts/zebes/config/polystrata): one resident model, OpenAI-compatible
# with llama-server's extras (/props, /slots, /v1/chat/completions/input_tokens).
# Harness-neutral facts; each harness maps them into its own provider schema.
#
# All models cap output at 32k and take images unless `vision = false` (no picture reader
# configured; Qwen4's runs on the CPU, see hosts/zebes/config/polystrata). `efforts` lists, lowest first, the levels the model's template accepts via
# chat_template_kwargs.reasoning_effort (enable_thinking = false really turns thinking off);
# harnesses default to the middle one. Models without `efforts` always think and expose no
# effort control.
hosts: rec {
  defaultModel = "qwen4-35b";
  baseUrl = "http://${hosts.zebes.ip}:11434/v1";
  maxTokens = 32768;
  models = [
    {
      id = defaultModel;
      name = "Qwen4";
      contextWindow = 262144;
      efforts = [
        "low"
        "high"
        "xhigh"
      ];
    }
  ];
}
