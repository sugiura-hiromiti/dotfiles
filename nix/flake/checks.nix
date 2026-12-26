{
  lib,
  self,
  disko,
  preservation,
  nixpkgs,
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
    {
      checks = import ../checks.nix {
        inherit
          preservation
          lib
          pkgs
          self
          disko
          nixpkgs
          library
          layers
          ;
        formattingCheck = config.treefmt.build.check config.treefmt.projectRoot;
        targetConfigNames = {
          home = targetConfigNamesForSystem "home" system;
          nixos = targetConfigNamesForSystem "nixos" system;
          darwin = targetConfigNamesForSystem "darwin" system;
        };
      };
    };
}
