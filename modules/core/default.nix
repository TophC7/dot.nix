# Core NixOS modules - required for all hosts
#
# mix.nix API v2 imports this for every host (modules/core) and adds ./home to
# home-manager.sharedModules. NixOS modules come from ./config via lib.fs.scanPaths.
#
# Available in specialArgs:
#   - host (host.user, host.isServer, host.hostName, etc.)
#   - inputs
#   - secrets (if configured via mix.secrets)
#
{
  inputs,
  config,
  host,
  lib,
  pkgs,
  secrets ? { },
  ...
}:
let
  nimbusSigningKey = secrets.service.nimbusNixSigning.publicKey or null;
in
{
  imports = lib.flatten [
    (lib.fs.scanPaths ./config)
    (lib.optionals (host.desktop != null) (lib.features [ "desktop" ]))
    inputs.bonk.nixosModules.default
  ];

  # bonk - NixOS workflow multitool (wraps nh, nix, nix-store).
  # Only enabled on hosts that have /repo or aren't minimal (skips compiling nh on caenus).
  programs.bonk = {
    enable = host.mounts.repo || !host.isMinimal;
    buildHost = "nimbus";
    flakePath = "/repo/Nix/dot.nix";
    extraArgs = [ "--impure" ];
  };

  # System-wide packages, root accessible
  environment.systemPackages =
    with pkgs;
    [
      coreutils # basic gnu utils
      curl
      eza # ls replacement
      ghostty.terminfo # xterm-ghostty for SSH sessions; ncurses already ships `ghostty`
      git
      git-crypt
      gtrash
      jq
      lazyjournal # journalctl viewer
      micro
      openssh
      unzip # zip extraction
      wget
      zip # zip compression
    ]
    ++ lib.optionals (host.system != "aarch64-linux") [
      # fresh-editor isn't cached on cache.nixos.org for aarch64-linux.
      fresh-editor
    ]
    ++ lib.optionals (host.mounts.repo || !host.isMinimal) [
      cachix
    ]
    ++ lib.optionals (!host.isMinimal) [
      ethtool
      gpg-tui
      nmap # network scanner
      pciutils
      sshfs
      unrar # rar extraction
      zellij
    ];

  # Enable print to PDF on desktops.
  services.printing.enable = host.desktop != null;

  ## Nixpkgs config ##
  nixpkgs.config = {
    allowUnfree = true;
    allowUnfreePredicate = _: true;
    permittedInsecurePackages = [
      "electron-39.8.10"
      "mbedtls-2.28.10"
      "proton-authenticator"
      "proton-pass"
    ];
  };

  nixpkgs.overlays = [
    # ponytail: remove once nixos-unstable picks up the nixpkgs master fix for
    # hid-parser's flit_core <4 pin against flit-core 4.2.0.
    (_final: prev: {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (_pyFinal: pyPrev: {
          hid-parser = pyPrev.hid-parser.overridePythonAttrs (old: {
            postPatch = (old.postPatch or "") + ''
              substituteInPlace pyproject.toml \
                --replace-warn "'flit_core >=3.2,<4'" "'flit_core'"
            '';
          });
        })
      ];
    })
  ];

  ## Localization ##
  i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";
  time.timeZone = lib.mkDefault "America/Puerto_Rico";
  networking.timeServers = [ "pool.ntp.org" ];

  ## Firmware and SUDO ##
  hardware.enableAllFirmware = lib.mkDefault true;

  security.sudo = {
    extraConfig = ''
      Defaults lecture = never
      Defaults pwfeedback
      Defaults timestamp_timeout=120
      Defaults env_keep+=SSH_AUTH_SOCK
    '';
  };

  ## Primary shell enablement ##
  programs.fish = {
    enable = true;
    useBabelfish = false;
  };
  environment.shells = with pkgs; [
    bash
    fish
  ];

  ## NIX NIX NIX ##
  documentation.nixos.enable = lib.mkForce false;
  nix = {
    registry = lib.mapAttrs (_: value: { flake = value; }) inputs;
    nixPath = lib.mapAttrsToList (key: value: "${key}=${value.to.path}") config.nix.registry;

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 20d";
    };

    settings = {
      connect-timeout = 5;
      # nh evaluates remote builds locally without forwarding --fallback.
      fallback = true;
      log-lines = 25;
      min-free = 128000000; # 128MB
      max-free = 1000000000; # 1GB

      trusted-users = [ "@wheel" ];
      auto-optimise-store = true;
      warn-dirty = false;
      allow-import-from-derivation = true;
      download-buffer-size = 2147483648; # 2GB

      experimental-features = [
        "nix-command"
        "flakes"
      ];

      # Custom packages are built on nimbus over SSH, not fetched from its HTTP cache.
      substituters = [
        "https://cache.nixos.org"
        "https://cache.numtide.com"
        "https://gufo.cachix.org"
        "https://mandara.cachix.org"
      ];

      # The daemon reads the private key at runtime; it never enters the Nix store.
      secret-key-files = lib.mkIf (host.hostName == "nimbus" && nimbusSigningKey != null) [
        "/var/lib/nix-signing/nimbus.sec"
      ];

      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        "gufo.cachix.org-1:rfZe3n4lHINgyoACKzs5EthIZmBNvEyCCtufUpth0PE="
        "mandara.cachix.org-1:oOp26vScHzVwCDKAGScpvgPFE8r06UQpDyCdA5u1gh8="
      ]
      ++ lib.optional (nimbusSigningKey != null) nimbusSigningKey;
    };
  };
}
