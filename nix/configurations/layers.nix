# The modules that the units of `nix/layers/` give a configuration of
# `target` (`home`, `nixos` or `darwin`): those of the class `common` and of
# the class `target`, of each unit of the base layer. Until the mechanism
# assembles the configurations, the old assembly reads the layers through
# this (docs/flake-modules.md 5); it reads the other layers when their first
# unit moves.
#
# A module of the body is wrapped with the rules of its layer
# (`nix/lib/layer-module.nix`), as the module tree of `nix/modules/` is. One
# of an exception, which the mechanism locates at its file below
# `nix/exception/`, is not: the rules do not reach what an exception holds,
# and it is not a writer (docs/flake-modules.md 4.4).
{ lib }:
let
  layerModule = import ../lib/layer-module.nix { inherit lib; };
  wrap =
    module: if lib.hasPrefix "nix/exception/" module._file then module else layerModule.base module;
in
layers: target:
lib.concatMap (unit: map wrap (unit.common ++ unit.${target})) (lib.attrValues layers.base)
