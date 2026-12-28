# Mandara desktop shell and login greeter for Niri hosts.
{
  config,
  host,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
  niriSession = "${config.programs.niri.package}/bin/niri-session";
in
{
  imports = [ inputs.mandara.nixosModules.default ];

  programs.mandara = {
    enable = lib.mkDefault true;
    package = lib.mkDefault inputs.mandara.packages.${system}.default;
    binaryCache.enable = lib.mkDefault true;
    monitorBrightness.enable = lib.mkDefault true;
    greeter.enable = lib.mkDefault true;
  };

  # Auto-login into Niri on boot; logging out falls back to Mandara Login.
  services.greetd.settings.initial_session = {
    command = lib.mkDefault niriSession;
    user = lib.mkDefault host.user.name;
  };

  # ponytail: Mandara's PulseAudio IPC parser rejects format encodings > 0x6
  # (0x7 = TrueHD, 0x8 = DTS-HD). Restrict IEC958 codecs on digital outputs
  # until upstream supports PulseAudio 13+ encodings.
  services.pipewire.wireplumber.extraConfig."55-mandara-iec958-codecs" = {
    "monitor.alsa.rules" = [
      {
        matches = [
          { "node.name" = "~alsa_output.*hdmi.*"; }
          { "node.name" = "~alsa_output.*iec958.*"; }
        ];
        actions.update-props = {
          "iec958.codecs" = [
            "PCM"
            "AC3"
            "EAC3"
            "DTS"
            "MPEG"
            "MPEG2-AAC"
          ];
        };
      }
    ];
  };
}
