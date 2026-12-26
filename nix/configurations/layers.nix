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
{ lib }:
let
  switches = import ../loader/interface.nix { inherit lib; };
  # The layers that the old assembly reads, from top to bottom, as the old
  # module tree gave its Features and Programs: the order of the modules
  # decides the order of lists such as `home.packages`. A layer gives its units
  # in the order of their names.
  read = [
    "features"
    "programs"
    "base"
  ];
in
layers: target:
let
  # The units of the layers that are not read yet.
  unread = lib.concatLists (
    lib.mapAttrsToList (layer: units: map (name: "layers.${layer}.${name}") (lib.attrNames units)) (
      removeAttrs layers read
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
    ++ modules;
in
lib.throwIf (unread != [ ])
  "${lib.concatStringsSep ", " unread}: the old assembly reads only the ${lib.concatStringsSep " and " read} layers so far, and reads another layer when the first unit of that layer moves (docs/flake-modules.md 5). Next: report it to the user, who decides whether the old assembly reads that layer now, or the unit stays in the current structure until then."
  (lib.concatMap (layer: lib.concatLists (lib.mapAttrsToList (modulesOf layer) layers.${layer})) read)
