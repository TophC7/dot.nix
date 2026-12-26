# Gufo on Norion (hosts/norion/config/gufo): Mistral 5 Nano Preview (NemoChonk-Nano-95B-A7B)
# with MTP drafting and Pixtral BF16 vision, OpenAI-compatible (+ /v1/responses, /v1/messages,
# /v1/chat/completions/input_tokens).
hosts: rec {
  defaultModel = "mistral-5-nano";
  baseUrl = "http://${hosts.norion.ip}:11434/v1";
  maxTokens = 32768;
  models = [
    {
      id = defaultModel;
      name = "Mistral 5 Nano";
      contextWindow = 409600;
      efforts = [
        "low"
        "high"
        "max"
      ];
    }
  ];
}
