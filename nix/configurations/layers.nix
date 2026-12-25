# The modules that the units of `nix/layers/` give a configuration of
# `target` (`home`, `nixos` or `darwin`): those of the class `common` and of
# the class `target`, of each unit of the Feature, Program and base layers,
# and the switches that the mechanism declares in the entry of each Feature,
# and of each Program that gives the configuration a module
# (`nix/loader/interface.nix`). A Host selects the Features of a machine in
# every configuration of it, and a Feature does not tell in which of them it
# takes effect, so each one has its switches in every configuration
# (docs/flake-modules.md 4.5). Until the mechanism assembles the
# configurations, the old assembly reads the layers through this
# (docs/flake-modules.md 5). It reads another layer when the first unit of
# that layer moves; until then, a unit there stops the evaluation instead of
# being dropped without a word.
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
  switches = import ../loader/interface.nix { inherit lib; };
  # The layers that the old assembly reads, each with the old rules for a
  # unit of it, by the unit's name.
  read = {
    base = _: layerModule.base;
    features = _: layerModule.feature;
    programs = layerModule.program;
  };
  wrap =
    layer: name: module:
    if lib.hasPrefix "nix/exception/" module._file then module else read.${layer} name module;
in
layers: target:
let
  # The units of the layers that are not read yet.
  unread = lib.concatLists (
    lib.mapAttrsToList (layer: units: map (name: "layers.${layer}.${name}") (lib.attrNames units)) (
      removeAttrs layers (lib.attrNames read)
    )
  );
  # The modules of the unit `name` of `layer`.
  modulesOf =
    layer: name: unit:
    let
      modules = unit.common ++ unit.${target};
    in
    lib.optional (unit ? interface && (layer == "features" || modules != [ ])) (switches {
      inherit layer name;
      inherit (unit) interface;
      class = target;
    })
    ++ map (wrap layer name) modules;
in
lib.throwIf (unread != [ ])
  "${lib.concatStringsSep ", " unread}: the old assembly reads only the ${lib.concatStringsSep " and " (lib.attrNames read)} layers so far, and reads another layer when the first unit of that layer moves (docs/flake-modules.md 5). Next: report it to the user, who decides whether the old assembly reads that layer now, or the unit goes in the current structure, under `nix/modules/`, until then."
  (
    # The layers from top to bottom, as the old module tree gives its
    # Features, and gave its Programs, before these modules: the order of the
    # modules decides the order of lists such as `home.packages`. A layer
    # gives its units in the order of their names, after the old modules, so
    # the units of a layer move from the last name to the first, and each
    # keeps its place.
    lib.concatMap (layer: lib.concatLists (lib.mapAttrsToList (modulesOf layer) layers.${layer})) [
      "features"
      "programs"
      "base"
    ]
  )
