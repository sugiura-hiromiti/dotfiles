{ inputs, self }:
# It reads the layers of the flake side (`config.layers`) into the
# configurations.
{ config, ... }:
let
  inherit (inputs.nixpkgs) lib;
  # The runtime contexts, which the base unit `identity` holds.
  runtimeContexts = config.layers.base.identity.values.runtime;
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
  # The Hosts and their configurations, as the tools read them: those of the
  # Hosts that are units, and those of the old registry.
  moved = import ../lib/host-configurations.nix { inherit lib; } {
    units = config.layers.hosts;
    runtime = runtimeContexts;
    inherit (config) configurations;
  };
  tools = {
    hosts = hosts // moved.hosts;
    hostNames = lib.attrNames tools.hosts;
    mkTargetConfigEntries =
      target: targets.mkTargetConfigEntries target ++ moved.mkTargetConfigEntries target;
    declaredNixosTargetEntries = targets.declaredNixosTargetEntries ++ moved.declaredNixosTargetEntries;
    declaredNixosHostsForSystem =
      system: targets.declaredNixosHostsForSystem system ++ moved.declaredNixosHostsForSystem system;
    targetConfigNamesForSystem =
      target: system:
      targets.targetConfigNamesForSystem target system ++ moved.targetConfigNamesForSystem target system;
    defaultTarget =
      selection: (if moved.hosts ? ${selection.hostName} then moved else targets).defaultTarget selection;
  };
  # The modules that the layers give a configuration of each class. The old
  # assembly reads them as the mechanism does, until the Hosts move
  # (docs/flake-modules.md 5).
  layerModules = import ../loader/modules.nix { inherit lib; } config.layers;
  common = import ../configurations/common.nix { inherit lib; };
  home = import ../configurations/home.nix {
    inherit (inputs)
      nixpkgs
      home-manager
      ;
    inherit (common) profileModules identityModule;
    inherit layerModules;
  };
  nixos = import ../configurations/nixos.nix {
    inherit lib home;
    inherit (inputs)
      nixpkgs
      home-manager
      ;
    inherit (common) profileModules identityModule;
    inherit (targets) mkHomeTargetConfig;
    inherit layerModules;
  };
  darwin = import ../configurations/darwin.nix {
    inherit lib;
    inherit (inputs) nix-darwin;
    inherit (common) profileModules identityModule;
    inherit layerModules;
  };
in
{
  imports = [
    # The mechanism (docs/flake-modules.md 3). It reads `nix/library/`,
    # `nix/layers/` and `nix/exception/`.
    (import ../loader { inherit lib; } {
      root = ../..;
      inherit inputs;
    })
    (import ./configurations.nix {
      inherit lib;
      inherit (targets) mkTargetConfigs;
      inherit home nixos darwin;
    })
    (import ./formatting.nix {
      inherit self;
      inherit (inputs) treefmt-nix;
    })
    (import ./apps.nix {
      inherit lib self;
      inherit (tools) hosts hostNames mkTargetConfigEntries;
    })
    (import ./dev-shells.nix { inherit lib; })
    (import ./installer.nix {
      inherit lib self;
      inherit (inputs) nixpkgs;
      inherit (tools) declaredNixosHostsForSystem declaredNixosTargetEntries defaultTarget;
    })
    (import ./checks.nix {
      inherit lib self;
      inherit (inputs)
        disko
        preservation
        nixpkgs
        ;
      inherit (targets) mkReadyTargetConfigEntries;
      inherit (tools) targetConfigNamesForSystem;
    })
    (import ./ci.nix {
      inherit lib self;
      inherit (tools) hosts defaultTarget;
      inherit (inputs) actions-nix nixpkgs;
    })
  ];
}
