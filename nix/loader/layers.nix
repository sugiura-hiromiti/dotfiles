# The layers on the flake side (nix/loader/default.nix 3, 4.1, 4.2 and 4.3). It
# takes the inputs of the flake, and a list of entries of `.nix` files, as
# `load.nix` has them, each with `path`: the files below `layers/`, at their
# path below `nix/`, and those of the exceptions (`exception.nix`). It gives
# the module of the layers, and `items`, what the files write of the outputs
# of the flake, as their paths name it.
#
# A unit is the directory `layers/<layer>/<name>/`. Its `<option>.nix`, and
# every `.nix` file below its `<option>/`, writes
# `layers.<layer>.<name>.<option>`:
#
# - `values`, in a unit of every layer. It merges key by key.
# - A class, `home`, `nixos`, `darwin` or `common`, in a unit of every layer
#   but the tools. It holds one module for each file, located at it, in a list
#   whose length is known without reading the files. A module keeps the rules
#   of its unit in a configuration (`configuration.nix`).
# - `interface`, in a Host, a Feature and a Program. From it, the mechanism
#   declares the switches of a Feature or a Program in its entry
#   (`interface.nix`), and makes the configurations of a Host (`hosts.nix`).
# - `formatter`, in a tool: the formatter of the flake.
#
# Of some options, a file writes the one item that it is named after:
# `<option>/<item>.nix` writes `layers.<layer>.<name>.<option>.<item>`. They are
# `tests`, in a unit of every layer, and `apps`, `checks`, `devShells` and
# `outputs`, in a tool. `outputs.nix` makes the outputs of the flake of them
# and of `formatter`. It knows their names without reading the files, so an
# error in a file stops only the output that the file writes (4.3).
#
# A `.nix` file of a unit that names none of its options stops the unit, and
# one outside every unit stops every layer but the tools, so that no file is
# dropped without a word (4.1). It leaves the tools because the devShell and
# the formatter are among them (4.3).
#
# A unit file gets `lib`, `config` and each input but `self`, by its name
# (4.3). `config` holds the library and the layers. A unit reads all of its
# own, and the values and the classes of the other units of its layer and the
# layers below (4.2). A tool, which makes outputs of the repository and of the
# configurations, also gets `source`, the source of the flake, and `outputs`,
# all the outputs of the flake, and its `config` holds the configurations
# (`assembly.nix`). A file of an exception has `guard`, which stops what it
# gives when its exception stops it. It writes the option that its path names,
# as a unit file does, but the other rules of the body do not reach what it
# holds, so it gets `self` too, and all of the flake side as `config` (4.4).
{ lib }:
{ entries, inputs }:
let
  inherit (import ./file.nix { inherit lib; })
    asked
    call
    returns
    quote
    ;
  restrict = import ./configuration.nix { inherit lib layers requested; };
  hosts = import ./hosts.nix { inherit lib; };

  # From top to bottom (nix/loader/default.nix 3).
  layers = [
    "tools"
    "hosts"
    "features"
    "programs"
    "base"
  ];
  classes = [
    "home"
    "nixos"
    "darwin"
    "common"
  ];
  # The layers whose units others request. The mechanism declares the
  # switches of each of their units in its entry, from its `interface`
  # (`interface.nix`).
  requested = [
    "features"
    "programs"
  ];
  # The classes of a unit of `layer`. A tool has none: it makes outputs of the
  # Hosts and the configurations, and gives a configuration nothing.
  classesOf = layer: lib.optionals (layer != "tools") classes;
  # The options of which a file writes the item that it is named after.
  itemized = [
    "apps"
    "checks"
    "devShells"
    "outputs"
    "tests"
  ];
  # The options of a unit of `layer`.
  unitOptions =
    layer:
    classesOf layer
    ++ [
      "values"
      "tests"
    ]
    ++ lib.optional (layer == "hosts" || lib.elem layer requested) "interface"
    ++ lib.optionals (layer == "tools") [
      "apps"
      "checks"
      "devShells"
      "formatter"
      "outputs"
    ];
  # The position of `layer`, counted from the top.
  depth = layer: lib.lists.findFirstIndex (candidate: candidate == layer) null layers;

  # What the file at `path` writes: its `layer`, its unit, `name`, and
  # `option`, the path of the option below the unit, which is null for a file
  # that names none of its options. Null for a file outside every unit.
  place =
    path:
    let
      parts = lib.splitString "/" path;
      layer = lib.elemAt parts 1;
      # The path below the unit, without the suffix of the file.
      below = lib.splitString "/" (lib.removeSuffix ".nix" (lib.concatStringsSep "/" (lib.drop 3 parts)));
      option = lib.head below;
    in
    if lib.length parts >= 4 && lib.head parts == "layers" && lib.elem layer layers then
      {
        inherit layer;
        name = lib.elemAt parts 2;
        option =
          if lib.elem option (unitOptions layer) then
            [ option ] ++ lib.optional (lib.elem option itemized) (lib.last below)
          else
            null;
      }
    else
      null;
  # The files outside every unit, which stop every layer but the tools (4.1 and
  # 4.3): none of them can be told to belong to a unit.
  outside = map (entry: entry.file) (lib.filter (entry: place entry.path == null) entries);

  # The inputs that a unit file gets, each by its name: all but `self` (4.3).
  # One with the name of another argument would hide it.
  named = removeAttrs inputs [ "self" ];
  clashes = lib.intersectLists [
    "config"
    "lib"
    "outputs"
    "source"
  ] (lib.attrNames named);

  # The sources of the inputs that the files of the unit `name` of `layer`
  # take. A module of the unit gets what the modules of these inputs give
  # (`configuration.nix`).
  sources =
    layer: name:
    let
      ofUnit = lib.filter (
        entry: !(entry ? guard) && lib.hasPrefix "layers/${layer}/${name}/" entry.path
      ) entries;
      taken = builtins.intersectAttrs (lib.mergeAttrsList (map (entry: asked entry.value) ofUnit)) named;
    in
    lib.concatMap (input: lib.optional (input ? outPath) (toString input.outPath)) (
      lib.attrValues taken
    );

  # The flake side as the file `file` of the unit `name` of `layer` reads it:
  # the library, all of its own unit, the values and the classes of the other
  # units of its layer and the layers below (4.2), and, in a tool, the
  # configurations. What it does not read of the layers keeps its name, but
  # reading it stops.
  view =
    file: layer: name: config:
    let
      refuse =
        path:
        throw "${file} reads `config.${lib.showOption path}`, but a unit reads only its own options, and the values and the modules of the units of its own layer and the layers below (nix/loader/default.nix 4.2).";
      ofUnit =
        other: unit: options:
        if other == layer && unit == name then
          options
        else
          lib.mapAttrs (
            option: value:
            if option == "values" || lib.elem option classes then
              value
            else
              refuse [
                "layers"
                other
                unit
                option
              ]
          ) options;
    in
    {
      inherit (config) library;
      layers = lib.mapAttrs (
        other: units:
        if depth other < depth layer then
          refuse [
            "layers"
            other
          ]
        else
          lib.mapAttrs (ofUnit other) units
      ) config.layers;
    }
    // lib.optionalAttrs (layer == "tools") { inherit (config) configurations; };

  # The arguments of a file of `layer`: `lib`, `config`, the inputs `available`,
  # each by its name, and, in a tool, the source of the flake and its outputs.
  arguments =
    layer: available: config:
    if clashes != [ ] then
      let
        one = lib.length clashes == 1;
      in
      throw "The ${if one then "input" else "inputs"} ${quote clashes} ${
        if one then "has the name of an argument" else "have the names of arguments"
      } that a file of the layers gets. Rename ${if one then "it" else "them"} in flake.nix (nix/loader/default.nix 4.3)."
    else
      available
      // {
        inherit lib config;
      }
      // lib.optionalAttrs (layer == "tools") {
        source = inputs.self.outPath;
        inherit (inputs.self) outputs;
      };

  # The module of a unit file. A class is a list of one module, so that its
  # length is known without reading the file. In a configuration, a module of
  # the body keeps the rules of `configuration.nix`; one of an exception keeps
  # none (4.4).
  unitModule =
    entry:
    let
      inherit (place entry.path) layer name option;
    in
    { config, ... }:
    let
      at = [
        "layers"
        layer
        name
      ]
      ++ option;
      value =
        if entry ? guard then
          entry.guard config (
            returns entry.file at (call entry.file (arguments layer inputs config) entry.value)
          )
        else
          returns entry.file at (
            call entry.file (arguments layer named (view entry.file layer name config)) entry.value
          );
      module =
        if entry ? guard then
          value
        else
          restrict {
            inherit (entry) file;
            inherit layer name;
            sources = sources layer name;
          } value;
    in
    {
      _file = entry.file;
      layers.${layer}.${name} = lib.setAttrByPath option (
        if lib.elem (lib.head option) classes then
          [ (lib.setDefaultModuleLocation entry.file module) ]
        else
          value
      );
    };

  # The module of a `.nix` file of a unit that names none of its options
  # (4.1). It defines an option of its own name, with the suffix, which no unit
  # declares, so that the unit stops without reading the file.
  strayModule =
    entry:
    let
      inherit (place entry.path) layer name;
    in
    {
      _file = "${entry.file}, which names no option of its unit (nix/loader/default.nix 4.1)";
      layers.${layer}.${name}.${baseNameOf entry.path} = throw "${entry.file} is not read.";
    };

  # The option `interface` of a unit of `layer`, a layer that has one. `config`
  # is the flake side.
  interface =
    config: layer:
    if layer == "hosts" then
      lib.mkOption {
        type = lib.types.submodule (
          hosts.interface {
            inherit (config) systems;
            inherit (config.layers.base.identity.values) runtime;
          }
        );
        default = { };
        description = "What the mechanism needs to make the configurations of the Host (`hosts.nix` of the mechanism).";
      }
    else
      lib.mkOption {
        type = lib.types.submodule {
          options = {
            gui = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Whether the unit needs a graphical session. Without one, it is not active.";
            };
            platforms = lib.mkOption {
              type = lib.types.nullOr (
                lib.types.listOf (
                  lib.types.enum [
                    "linux"
                    "darwin"
                  ]
                )
              );
              default = null;
              description = "The platforms, by the kernel names of nixpkgs, on which a Home configuration may enable the unit; null for every platform. A NixOS or nix-darwin configuration runs on the platform of its class.";
            };
          };
        };
        default = { };
        description = "What the mechanism needs to declare the switches of the unit in its entry: `enable`, `requestedBy`, `active` and `requests` (`interface.nix` of the mechanism).";
      };

  # A unit of `layer` on the flake side, `config`.
  unit =
    config: layer:
    lib.types.submodule {
      options =
        lib.genAttrs (classesOf layer) (
          class:
          lib.mkOption {
            type = lib.types.listOf lib.types.raw;
            default = [ ];
            description = "The ${class} modules of the unit, one for each file, located at it.";
          }
        )
        // {
          values = lib.mkOption {
            type = lib.types.lazyAttrsOf lib.types.raw;
            default = { };
            description = "The values and functions of the unit that do not change with the configuration (nix/loader/default.nix 4.1). The files of the option merge key by key.";
          };
          tests = lib.mkOption {
            type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.package);
            default = { };
            description = "The tests of the unit, by name: each a function that gives the derivation of the test for `pkgs`, of a Linux platform. It becomes a check (`outputs.nix` of the mechanism).";
          };
        }
        // lib.optionalAttrs (lib.elem "interface" (unitOptions layer)) {
          interface = interface config layer;
        }
        // lib.optionalAttrs (layer == "tools") {
          apps = lib.mkOption {
            type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.raw);
            default = { };
            description = "The apps of the flake that the tool writes, by name: each a function that gives the app for `pkgs`, of every platform of the flake.";
          };
          checks = lib.mkOption {
            type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.package);
            default = { };
            description = "The checks of the flake that the tool writes, by name: each a function that gives the derivation of the check for `pkgs`, of every platform of the flake. A test of the tool that is to run on every platform is one too.";
          };
          devShells = lib.mkOption {
            type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.package);
            default = { };
            description = "The devShells of the flake that the tool writes, by name: each a function that gives the devShell for `pkgs`, of every platform of the flake.";
          };
          formatter = lib.mkOption {
            type = lib.types.functionTo lib.types.package;
            description = "The formatter of the flake, a function that gives it for `pkgs`, of every platform of the flake. One tool writes it.";
          };
          outputs = lib.mkOption {
            type = lib.types.lazyAttrsOf lib.types.raw;
            default = { };
            description = "The other outputs of the flake that the tool writes, by name.";
          };
        };
    };
  placed = lib.filter (entry: place entry.path != null) entries;
in
{
  # What the files write of the outputs of the flake (`outputs.nix`), each as
  # `place` has it: the items, and the formatter. A file of an exception may
  # write what one of the body writes.
  items = lib.unique (
    lib.filter (
      { option, ... }: option != null && lib.elem (lib.head option) (itemized ++ [ "formatter" ])
    ) (map (entry: place entry.path) placed)
  );

  module.imports =
    map (
      entry: if (place entry.path).option != null then unitModule entry else strayModule entry
    ) placed
    ++ [
      (
        { config, ... }:
        {
          _file = ./layers.nix;
          options.layers = lib.genAttrs layers (
            layer:
            lib.mkOption {
              type = lib.types.lazyAttrsOf (unit config layer);
              default = { };
              apply =
                units:
                if outside == [ ] || layer == "tools" then
                  units
                else
                  throw "${quote outside} ${
                    if lib.length outside == 1 then "is" else "are"
                  } in no unit. A `.nix` file of `nix/layers/` belongs to a unit, `nix/layers/<layer>/<name>/`, where <layer> is one of ${quote layers}. One of an exception, `nix/exception/<name>/`, is its `exception.nix`, or belongs to a unit below its `layers/`, at the path that the unit has below `nix/`. A file that belongs to none does not end in `.nix` (nix/loader/default.nix 3, 4.1 and 4.4).";
              description = "The units of the ${layer} layer, by name (nix/loader/default.nix 3).";
            }
          );
        }
      )
    ];
}
