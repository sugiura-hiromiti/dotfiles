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
  # The layers of the flake (`nix/loader/`).
  inherit (config) layers;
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
      checks =
        import ../checks.nix {
          inherit
            preservation
            lib
            pkgs
            self
            disko
            nixpkgs
            layers
            ;
          targetConfigNames = {
            home = targetConfigNamesForSystem "home" system;
            nixos = targetConfigNamesForSystem "nixos" system;
            darwin = targetConfigNamesForSystem "darwin" system;
          };
        }
        // {
          # All the checks that need no VM, for CI (`nix/ci/jobs.nix`). The name
          # of one that needs a VM ends in `-vm`.
          non-vm = pkgs.linkFarm "non-vm-checks" (
            lib.filterAttrs (name: _: !lib.hasSuffix "-vm" name) config.checks
          );
        };
    };
}
