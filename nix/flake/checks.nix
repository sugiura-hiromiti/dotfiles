{
  home-manager,
  lib,
  self,
  disko,
  preservation,
  nixpkgs,
  nixos,
  darwin,
  mkTargetConfigEntries,
  mkReadyTargetConfigEntries,
  targetConfigNamesForSystem,
}:
{ config, ... }:
let
  # The library and the layers of the flake (`nix/loader/`), whose tests
  # become checks.
  inherit (config) library layers;
in
{
  perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    let
      nixosTargetEntries = lib.filter (entry: entry.config.system == system) (
        mkReadyTargetConfigEntries "nixos"
      );
    in
    {

      checks = import ../checks.nix {
        inherit
          home-manager
          nixosTargetEntries
          preservation
          lib
          pkgs
          self
          disko
          nixpkgs
          nixos
          darwin
          library
          layers
          ;
        deploymentNixosTargetEntries = mkReadyTargetConfigEntries "nixos";
        deploymentDarwinTargetEntries = mkTargetConfigEntries "darwin";
        formattingCheck = config.treefmt.build.check config.treefmt.projectRoot;
        targetConfigNames = {
          home = targetConfigNamesForSystem "home" system;
          nixos = targetConfigNamesForSystem "nixos" system;
          darwin = targetConfigNamesForSystem "darwin" system;
        };
      };
    };
}
