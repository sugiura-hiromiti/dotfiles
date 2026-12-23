# The modules that are not in `nix/layers/` yet read `library.settings` here,
# through the mechanism, until they move (docs/flake-modules.md 5).
{ lib }:
(lib.evalModules {
  modules = [ (import ../loader { inherit lib; } { root = ../..; }) ];
}).config.library.settings
