# The import list of module trees under `nix/modules/`. A root holds up to
# three layers: Features (`features/<name>.nix`), Programs
# (`programs/<name>/default.nix`), and base settings (`base/<name>.nix`).
#
# The list takes the layers in that order. Within a layer, it takes the roots
# in the given order and the entries of each root by name, so the shared
# interfaces come before the Features of a target when `nix/modules/shared`
# is the first root. A directory under `features/` or `base/` is not loaded:
# the module that owns it imports it.
#
# The modules are wrapped with the rules of their layer (`layer-module.nix`).
{ lib }:
roots:
let
  layerModule = import ./layer-module.nix { inherit lib; };
  entries = directory: lib.optionalAttrs (builtins.pathExists directory) (builtins.readDir directory);
  # Regular `.nix` files, by name.
  files =
    directory:
    lib.mapAttrsToList (name: _: directory + "/${name}") (
      lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".nix" name) (entries directory)
    );
  # Subdirectories with a `default.nix`, by name.
  directories =
    directory:
    lib.mapAttrsToList (name: _: directory + "/${name}") (
      lib.filterAttrs (
        name: type: type == "directory" && builtins.pathExists (directory + "/${name}/default.nix")
      ) (entries directory)
    );
  layers = [
    {
      name = "features";
      load = directory: map layerModule.feature (files directory);
    }
    {
      name = "programs";
      load = directory: map (path: layerModule.program (baseNameOf path) path) (directories directory);
    }
    {
      name = "base";
      load = directory: map layerModule.base (files directory);
    }
  ];
in
lib.concatMap (layer: lib.concatMap (root: layer.load (root + "/${layer.name}")) roots) layers
