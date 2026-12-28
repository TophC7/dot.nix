{
  inputs,
  lib,
  pkgs,
  secrets,
  host,
  ...
}:
let
  enable = true;
  axophyte = inputs.axophyte.packages.${pkgs.stdenv.hostPlatform.system}.chat;
  norion = import ../../../modules/features/agents/_norion-models.nix { norion = host; };
  creds = secrets.service.discord.axophyte;
  # Guild ID → Axophyte's forum there, or null for mentions and replies only.
  servers = {
    "900599333538390027" = "1557542849275236372";
    "388046572581289985" = "1557624218861174854";
  };
in
lib.mkIf enable {
  systemd.services.axophyte = {
    description = "Axophyte Discord forum chatbot";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [
      "network-online.target"
      "gufo.service"
    ];
    environment = {
      AXO_DISCORD_TOKEN = creds.token;
      AXO_TAVILY_KEY = creds.tavily;
      AXO_SERVERS = builtins.toJSON servers;
      AXO_DM_USERS = "232223797317599234";
      AXO_GUFO_URL = "http://${host.ip}:11434";
      AXO_MODEL = norion.defaultModel;
      HOME = "/var/lib/axophyte";
    };
    serviceConfig = {
      ExecStart = lib.getExe axophyte;
      DynamicUser = true;
      StateDirectory = "axophyte";
      StateDirectoryMode = "0700";
      WorkingDirectory = "/var/lib/axophyte";
      UMask = "0077";
      Restart = "on-failure";
      RestartSec = "30s";
      ProtectHome = true;
      PrivateDevices = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectKernelLogs = true;
      ProtectControlGroups = true;
      ProtectClock = true;
      ProtectHostname = true;
      ProtectProc = "invisible";
      ProcSubset = "pid";
      RestrictAddressFamilies = [
        "AF_UNIX"
        "AF_INET"
      ];
      RestrictNamespaces = true;
      RestrictRealtime = true;
      LockPersonality = true;
      CapabilityBoundingSet = "";
      SystemCallArchitectures = "native";
      SystemCallFilter = [ "@system-service" ];
      # No MemoryDenyWriteExecute: Bun's JIT needs writable executable pages.
      # Host data the bot never needs; /repo and /tank are Nimbus NFS automounts.
      InaccessiblePaths = [
        "-/repo"
        "-/tank"
        "-/hold"
      ];
      # Public internet (Discord, Parallel, and Tavily), DNS and the local Gufo server only.
      IPAddressDeny = [
        "localhost"
        "link-local"
        "multicast"
        "10.0.0.0/8"
        "172.16.0.0/12"
        "192.168.0.0/16"
        "100.64.0.0/10"
      ];
      IPAddressAllow = [
        "10.5.5.1/32" # Norion DNS resolver (nexus)
        "${host.ip}/32"
      ];
    };
  };
}
