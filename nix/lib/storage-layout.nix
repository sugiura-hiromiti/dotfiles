# The layout of the disk, which the base unit `storage` holds
# (`nix/layers/base/storage/values.nix`). The installer reads it here, through
# the mechanism, until it moves (docs/flake-modules.md 5).
{ lib }:
(lib.evalModules {
  modules = [ (import ../loader { inherit lib; } { root = ../..; }) ];
}).config.layers.base.storage.values.layout
