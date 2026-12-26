# The modules that the units give a configuration of `class` (`home`, `nixos`
# or `darwin`) of the Host `host`, out of `layers`, the units on the flake side
# (docs/flake-modules.md 3 and 4.5): those of the class `common` and of
# `class`, of the Host and of each unit of the Feature, Program and base
# layers, and the switches that the mechanism declares in the entry of each
# Feature, and of each Program that gives the configuration a module
# (`interface.nix`). A Host selects the Features of a machine in every
# configuration of it, and a Feature does not tell in which of them it takes
# effect, so each one has its switches in every configuration.
#
# The layers give their modules from top to bottom, and the units of a layer in
# the order of their names. The order of the modules decides the order of
# lists such as `home.packages`.
#
# A class file of the Host that none of its `targets` reads stops the
# configurations of the Host, so that no file is dropped without a word (4.1).
#
# Until the Hosts move, the old assembly gives no `host`, and adds the modules
# of the Host itself (docs/flake-modules.md 5).
{ lib }:
layers:
{
  class,
  host ? null,
}:
let
  inherit (import ./file.nix { inherit lib; }) quote;
  switches = import ./interface.nix { inherit lib; };

  ofHost =
    let
      unit = layers.hosts.${host};
      unread = lib.filter (other: unit.${other} != [ ]) (
        lib.subtractLists unit.interface.targets [
          "home"
          "nixos"
          "darwin"
        ]
      );
    in
    lib.throwIf (unread != [ ])
      "The Host `${host}` has modules of ${quote unread}, but its `interface` names no such target, so no configuration reads them (docs/flake-modules.md 4.1)."
      (unit.common ++ unit.${class});

  # The modules of the unit `name` of `layer`, a layer below the Hosts.
  ofUnit =
    layer: name: unit:
    let
      modules = unit.common ++ unit.${class};
    in
    lib.optional (unit ? interface && (layer == "features" || modules != [ ])) (switches {
      inherit layer name class;
      inherit (unit) interface;
    })
    ++ modules;
in
lib.optionals (host != null) ofHost
++ lib.concatMap (layer: lib.concatLists (lib.mapAttrsToList (ofUnit layer) layers.${layer})) [
  "features"
  "programs"
  "base"
]
