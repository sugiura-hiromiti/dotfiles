{ inputs, self }:
# It reads the layers of the flake side (`config.layers`) into the
# configurations.
{ config, ... }:
let
  inherit (inputs.nixpkgs) lib;
  runtimeContexts = import ../runtime-contexts.nix;
  targetNames = import ../lib/target-names.nix { inherit lib; };
  hostRegistry = import ../lib/hosts.nix {
    inherit lib runtimeContexts;
    hostDir = ../profiles/hosts;
  };
  inherit (hostRegistry) hosts hostNames;
  runtime = import ../lib/runtime.nix {
    inherit lib runtimeContexts;
  };
  targets = import ../lib/targets.nix {
    inherit
      lib
      hosts
      hostNames
      runtime
      targetNames
      ;
  };
  # The modules that the layers give a configuration of each target.
  layerModules = import ../configurations/layers.nix { inherit lib; } config.layers;
  common = import ../configurations/common.nix {
    inherit lib;
    inherit (inputs) nix-agent;
  };
  home = import ../configurations/home.nix {
    inherit (inputs)
      glide
      nixpkgs
      nur
      home-manager
      reaper-flake
      catppuccin
      nix-index-database
      mcp-servers-nix
      i-have-adhd
      interview-me
      urd
      ;
    inherit (common) profileModules runtimeModule commonSpecialArgs;
    inherit layerModules;
  };
  nixos = import ../configurations/nixos.nix {
    inherit lib home;
    inherit (inputs)
      fcitx-virtualkeyboard-adapter
      nixpkgs
      preservation
      disko
      catppuccin
      nix-agent
      nix-hazkey
      home-manager
      ;
    inherit (common) profileModules runtimeModule systemSpecialArgs;
    inherit (targets) mkHomeTargetConfig;
    inherit layerModules;
  };
  darwin = import ../configurations/darwin.nix {
    inherit lib;
    inherit (inputs) nix-darwin catppuccin;
    inherit (common) profileModules runtimeModule systemSpecialArgs;
    inherit layerModules;
  };
in
{
  systems = lib.unique (map (host: hosts.${host}.system) hostNames);
  imports = [
    # The mechanism (docs/flake-modules.md 3). It reads `nix/library/`,
    # `nix/layers/` and `nix/exception/`.
    (import ../loader { inherit lib; } {
      root = ../..;
      inherit inputs;
    })
    (import ./configurations.nix {
      inherit (targets) mkTargetConfigs;
      inherit home nixos darwin;
    })
    (import ./formatting.nix {
      inherit self;
      inherit (inputs) treefmt-nix;
    })
    (import ./apps.nix {
      inherit
        lib
        self
        hosts
        hostNames
        ;
      inherit (targets) mkTargetConfigEntries;
    })
    (import ./dev-shells.nix { inherit lib; })
    (import ./installer.nix {
      inherit lib self;
      inherit (inputs) nixpkgs;
      inherit (targets) declaredNixosHostsForSystem declaredNixosTargetEntries defaultTarget;
    })
    (import ./checks.nix {
      inherit
        lib
        self
        nixos
        darwin
        ;
      inherit (inputs)
        disko
        preservation
        home-manager
        nixpkgs
        ;
      inherit (targets) mkReadyTargetConfigEntries mkTargetConfigEntries targetConfigNamesForSystem;
    })
    (import ./ci.nix {
      inherit lib self hosts;
      inherit (targets) defaultTarget;
      inherit (inputs) actions-nix nixpkgs;
    })
  ];
}
