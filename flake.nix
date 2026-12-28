{
  description = "Toph's Nix-Config";

  inputs = {
    # Derive nixpkgs from mix-nix for cache coherence
    # This ensures mix.nix packages use cached builds
    nixpkgs.follows = "mix-nix/nixpkgs";
    nixpkgs-stable.follows = "mix-nix/nixpkgs-stable";

    ## NixOS ##

    flake-parts.url = "github:hercules-ci/flake-parts";
    systems-linux.url = "github:nix-systems/default-linux";

    hardware = {
      url = "github:nixos/nixos-hardware";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mix-nix = {
      # url = "github:tophc7/mix.nix";
      url = "git+file:///repo/Nix/mix.nix";
      # Don't override nixpkgs - let mix.nix control it for cache hits
    };

    ## VM tools ##

    nixvirt = {
      url = "https://flakehub.com/f/AshleyYakeley/NixVirt/*.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };

    ## Theming ##

    # Keep mandara's pinned nixpkgs: mandara.cachix.org prebuilt binaries are keyed to it.
    mandara.url = "github:theHamdiz/mandara";

    anker-c200 = {
      url = "git+https://git.ryot.foo/toph/anker-powerconf-c200-linux";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    niri = {
      url = "github:TophC7/niri";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nautilus-my-computer = {
      url = "github:yannmasoch/nautilus-my-computer?dir=packaging/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rose-pine-hyprcursor = {
      url = "github:ndom91/rose-pine-hyprcursor";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ## Gaming ##

    bedrock-on-linux = {
      url = "github:Wyze3306/BedrockOnLinux";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    play = {
      # url = "github:tophc7/play.nix";
      url = "git+file:///repo/Nix/play.nix";
      inputs = {
        home-manager.follows = "home-manager";
        mix-nix.follows = "mix-nix";
        nixpkgs.follows = "nixpkgs";
      };
    };

    wayscope = {
      # url = "github:tophc7/wayscope";
      url = "git+file:///repo/rust/wayscope";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ## Misc ##

    bonk = {
      # url = "github:tophc7/bonk";
      url = "git+file:///repo/rust/bonk";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake/beta";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Keep llm-agents' pinned nixpkgs: Numtide's prebuilt binaries are keyed to it.
    llm-agents.url = "github:numtide/llm-agents.nix";

    # Keep gufo's pinned nixpkgs/ROCm 10.1: gufo.cachix.org prebuilt binaries are keyed to it.
    gufo.url = "github:gufo-org/gufo";

    axome = {
      # url = "git+ssh://git@git.ryot.foo:222/toph/Axome.git";
      url = "git+file:///repo/rust/Axome";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.bun2nix.inputs.systems.follows = "systems-linux";
    };

    bard = {
      # url = "git+https://git.ryot.foo/toph/Bard.git";
      url = "git+file:///repo/misc/bard";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.bun2nix.inputs.systems.follows = "systems-linux";
    };

    axophyte = {
      # url = "git+https://git.ryot.foo/toph/Axophyte.git";
      url = "git+file:///repo/misc/axophyte";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.bun2nix.inputs.systems.follows = "systems-linux";
    };

  };

  outputs =
    inputs@{ flake-parts, ... }:
    let
      # Extend nixpkgs lib with mix.nix utilities BEFORE entering flake-parts
      # This gives us lib.fs.*, lib.hosts.*, lib.desktop.*, etc.
      lib = inputs.mix-nix.lib;
    in
    flake-parts.lib.mkFlake
      {
        inherit inputs;
        specialArgs = { inherit lib; };
      }
      {
        imports = [
          inputs.mix-nix.flakeModules.default
          ./mix
          ./devshell.nix
        ];

        systems = [
          "x86_64-linux"
          "aarch64-linux"
        ];
      };
}
