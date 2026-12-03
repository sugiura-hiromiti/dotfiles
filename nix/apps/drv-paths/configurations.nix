# The derivation that builds each configuration of the flake at `source`,
# grouped by kind. The drv-paths app evaluates this with nix-eval-jobs.
{ source }:
let
  flake = builtins.getFlake "path:${source}";
in
builtins.mapAttrs (
  _: kind: builtins.mapAttrs (_: kind.derivation) (flake.${kind.flakeOutput} or { })
) (import ../../lib/configuration-outputs.nix)
