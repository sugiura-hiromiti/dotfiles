# The outputs that hold the configurations, which the mechanism makes of the
# Hosts (`nix/loader/assembly.nix`). One that is not ready cannot be
# evaluated, so the flake does not have it.
{ config, lib, ... }:
let
  ready =
    class:
    lib.mapAttrs (_: one: one.configuration) (
      lib.filterAttrs (_: one: one.ready) config.configurations.${class}
    );
in
{
  flake = {
    homeConfigurations = ready "home";
    nixosConfigurations = ready "nixos";
    darwinConfigurations = ready "darwin";
  };
}
