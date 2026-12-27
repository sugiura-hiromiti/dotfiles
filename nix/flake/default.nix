{ inputs, self }:
{ config, ... }:
let
  inherit (inputs.nixpkgs) lib;
  # The Hosts and their configurations, as the tools read them.
  registry = import ../lib/host-configurations.nix { inherit lib; } {
    units = config.layers.hosts;
    inherit (config.layers.base.identity.values) runtime;
    inherit (config) configurations;
  };
in
{
  imports = [
    # The mechanism (docs/flake-modules.md 3). It reads `nix/library/`,
    # `nix/layers/` and `nix/exception/`, and makes the configurations.
    (import ../loader { inherit lib; } {
      root = ../..;
      inherit inputs;
    })
    ../loader/flake-parts.nix
    (import ./apps.nix {
      inherit lib self;
      inherit (registry) hosts hostNames mkTargetConfigEntries;
    })
    ./dev-shells.nix
    (import ./installer.nix {
      inherit lib self;
      inherit (inputs) nixpkgs;
      inherit (registry) declaredNixosHostsForSystem declaredNixosTargetEntries defaultTarget;
    })
    (import ./checks.nix {
      inherit lib self;
      inherit (inputs)
        disko
        preservation
        nixpkgs
        ;
    })
    (import ./ci.nix {
      inherit lib self;
      inherit (registry) hosts defaultTarget;
      inherit (inputs) actions-nix nixpkgs;
    })
  ];
}
