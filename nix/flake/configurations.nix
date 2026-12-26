# The outputs that hold the configurations. The mechanism makes those of the
# Hosts in `nix/layers/hosts/` (`nix/loader/assembly.nix`), and the old
# assembly those of the Hosts that have not moved (docs/flake-modules.md 5).
{
  lib,
  mkTargetConfigs,
  home,
  nixos,
  darwin,
}:
{ config, ... }:
let
  # The configurations of `class` that the mechanism makes. One that is not
  # ready cannot be evaluated, so the flake does not have it.
  ready =
    class:
    lib.mapAttrs (_: one: one.configuration) (
      lib.filterAttrs (_: one: one.ready) config.configurations.${class}
    );
in
{
  flake = {
    homeConfigurations = mkTargetConfigs "home" home.build // ready "home";
    nixosConfigurations = mkTargetConfigs "nixos" nixos.build // ready "nixos";
    darwinConfigurations = mkTargetConfigs "darwin" darwin.build // ready "darwin";
  };
}
