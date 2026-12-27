{
  lib,
  self,
  disko,
  preservation,
  nixpkgs,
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
