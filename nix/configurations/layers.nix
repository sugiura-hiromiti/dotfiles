# The modules that the units of `nix/layers/` give a configuration of
# `target` (`home`, `nixos` or `darwin`): those of the class `common` and of
# the class `target`, of each unit of the base layer. Until the mechanism
# assembles the configurations, the old assembly reads the layers through
# this (docs/flake-modules.md 5). It reads another layer when the first unit
# of that layer moves; until then, a unit there stops the evaluation instead
# of being dropped without a word.
#
# A module of the body is wrapped with the rules of its layer
# (`nix/lib/layer-module.nix`), as the module tree of `nix/modules/` is, but
# what it imports, such as an upstream module, is not: the rules of the
# mechanism do not reach it either (docs/flake-modules.md 4.1). One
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
let
  # The units of the layers that are not read yet.
  unread = lib.concatLists (
    lib.mapAttrsToList (layer: units: map (name: "layers.${layer}.${name}") (lib.attrNames units)) (
      removeAttrs layers [ "base" ]
    )
  );
in
lib.throwIf (unread != [ ])
  "${lib.concatStringsSep ", " unread}: the old assembly reads only the base layer so far, and reads another layer when the first unit of that layer moves (docs/flake-modules.md 5). Next: report it to the user, who decides whether the old assembly reads that layer now, or the unit goes in the current structure, under `nix/modules/`, until then."
  (lib.concatMap (unit: map wrap (unit.common ++ unit.${target})) (lib.attrValues layers.base))
