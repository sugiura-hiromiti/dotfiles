# The rules that a module of a unit keeps in a configuration
# (nix/loader/default.nix 4.1, 4.2 and 4.3). `layers.nix` puts them on each
# module that a file of a unit gives a class; a module of an exception keeps
# none (4.4).
#
# A module of a unit declares options only in the entry of its unit,
# `dotfiles.<layer>.<name>`; a declaration elsewhere, or in a Host, which has
# no entry, stops the configuration (4.1). It writes its own entry, the
# entries of the layers below its own, and, in a Program or base, the upstream
# options, which are the options outside `dotfiles` but `_module`, the module
# system's own (4.1 and 4.2). A write elsewhere is a failed assertion that
# names the file, not an error when the module is read: what a module writes
# below `dotfiles` may depend on the configuration, which is not there before
# every module is read. The rule reads the names below `mkIf`, `mkMerge` and
# `mkOverride`, as the module system pushes them down, without evaluating the
# conditions, so that a write that a condition turns off counts too.
#
# Of an upstream value that does not merge, only one file is the writer (4.1):
# `writers.nix` compares what the files of the Programs and base write.
#
# In the entries of the layers whose units others request, the mechanism
# writes the switches (`interface.nix`): what enables a unit is the selection
# of a Host, or the request of an active unit, which a unit writes in its own
# `requests` (4.2). So a module of a unit writes no `requestedBy` or `active`
# of an entry and no `requests` of another unit, and a module of a Feature or
# a Program writes no `enable` either, with a failed assertion of its own.
#
# A module of a unit gets only the arguments that it names (4.3):
#
# - `lib` and `pkgs`.
# - `config`, where it reads the entries of its own layer and the layers
#   below, and, in a Program or base, the upstream options (4.2).
# - `options`, with the types of the options in the same places. Their values
#   would lead around the rule on `config`.
# - What a module of an input gives with `_module.args`, in a unit that takes
#   the input.
#
# The other places of `config` and `options` keep their names, and so does an
# argument that the module does not get, such as `osConfig`, the system around
# a Home. Reading one stops the configuration, with an error that names the
# file.
#
# The rules read the module that the file gives, in each form of a module: a
# function, an attribute set, or a path, which they import at the key and the
# location that the module system would give it. They do not reach the
# modules in `imports`, which get the arguments as they are: an upstream
# module, which a unit imports, declares, writes and reads the upstream
# options, and is not told apart from a module that the file writes there. So
# a Host and a Feature, which do not touch the upstream options, neither
# import a module nor disable one (4.2).
#
# The module that the file gives is located at the file: its `_file` and its
# `key` are the file, as the module system locates a module that it reads
# from a file.
{
  lib,
  layers,
  requested,
}:
let
  inherit (import ./file.nix { inherit lib; }) quote;
  writers = import ./writers.nix { inherit lib; };

  # The paths of the options that `options`, the declarations of a module,
  # declares, below `path`.
  declared =
    path: options:
    if lib.isOption options then
      [ path ]
    else
      lib.concatLists (lib.mapAttrsToList (name: declared (path ++ [ name ])) options);

  # The definitions that `module`, an attribute set, makes, as the module
  # system reads them (`unifyModuleSyntax` in `lib/modules.nix` of nixpkgs).
  written =
    module:
    (
      if module ? config || module ? options then
        [ (module.config or { }) ] ++ lib.optional (module ? meta) { inherit (module) meta; }
      else
        [
          (removeAttrs module [
            "_class"
            "_file"
            "key"
            "disabledModules"
            "require"
            "imports"
            "freeformType"
          ])
        ]
    )
    ++ lib.optional (module ? freeformType) { _module.freeformType = module.freeformType; };
  # The values that `value`, a definition of attribute sets, holds below
  # `mkIf`, `mkMerge` and `mkOverride`, whatever the conditions: the
  # properties that the module system pushes down into an attribute set
  # (`pushDownProperties`).
  open =
    value:
    let
      type = value._type or null;
    in
    if type == "merge" then
      lib.concatMap open value.contents
    else if type == "if" || type == "override" then
      open value.content
    else
      [ value ];
  # The names that `definitions` write, each with the definitions that they
  # give it. A definition that is no attribute set, where the module system
  # expects one, stops the module system on its own.
  names = definitions: lib.zipAttrs (lib.filter lib.isAttrs (lib.concatMap open definitions));

  # `options`, a tree of options at `path`, with only the types of the options:
  # reading another attribute of one stops, with an error that names the file
  # `file`.
  types =
    file: path: options:
    if lib.isOption options then
      lib.mapAttrs (
        attribute: value:
        if
          lib.elem attribute [
            "_type"
            "type"
          ]
        then
          value
        else
          throw "${file} reads `${
            lib.showOption (path ++ [ attribute ])
          }`, but `options` shows a module of a unit only the types of the options. It reads their values in `config` (nix/loader/default.nix 4.3)."
      ) options
    else
      lib.mapAttrs (name: types file (path ++ [ name ])) options;
in
# The module `module`, which the file `file` gives a class of the unit `name`
# of `layer`, with the rules. `sources` holds the source of each input that the
# files of the unit take.
{
  file,
  layer,
  name,
  sources,
}:
let
  # The entry of the unit. A Host has none: it writes the entries of the layers
  # below.
  entry =
    if layer == "hosts" then
      null
    else
      [
        "dotfiles"
        layer
        name
      ];
  # The layers below the layer of the unit.
  below = lib.drop (lib.lists.findFirstIndex (other: other == layer) null layers + 1) layers;
  # Whether the unit reaches the upstream options: a module of it writes and
  # reads them, and imports the modules that declare them (4.1 and 4.2).
  upstream = lib.elem layer [
    "programs"
    "base"
  ];
  # Whether a module of the unit writes and reads `option`, an option outside
  # `dotfiles`.
  reaches = option: upstream && option != "_module";
  # `values`, the argument `argument`, `config` or `options`, as a module of the
  # unit reads it: the entries of its own layer and the layers below, and, in a
  # Program or base, the upstream options. The other places keep their names,
  # but reading one stops.
  view =
    argument:
    lib.mapAttrs (
      option: value:
      if option == "dotfiles" then
        lib.mapAttrs (
          other: units:
          if other == layer || lib.elem other below then
            units
          else
            refuse [
              argument
              "dotfiles"
              other
            ]
        ) value
      else if reaches option then
        value
      else
        refuse [
          argument
          option
        ]
    );
  # What reading `path`, a place that the unit does not read, gives: an error
  # that names the file.
  refuse =
    path:
    throw "${file} reads `${lib.showOption path}`, but a module of a unit reads only the entries of its own layer and the layers below, and, in a Program or base, the upstream options (nix/loader/default.nix 4.2).";
  # The arguments that a module of the unit gets, out of `arguments`, those that
  # the module system has for it. `asked` holds the names of the ones that it
  # names.
  give =
    asked: arguments:
    lib.mapAttrs (
      argument: _:
      if argument == "lib" || argument == "pkgs" then
        arguments.${argument}
      else if argument == "config" then
        view "config" arguments.config
      else if argument == "options" then
        types file [ "options" ] (view "options" arguments.options)
      else if lib.any (gives argument) arguments.options._module.args.definitionsWithLocations then
        arguments.config._module.args.${argument}
      else
        throw "${file} asks for `${argument}`, which it does not get. A module of a unit gets `config`, `lib`, `options` and `pkgs`, and, in a unit that takes an input, what the modules of the input give with `_module.args` (nix/loader/default.nix 4.3)."
    ) asked;
  # Whether `definition`, one of `_module.args`, is of a module of an input that
  # the unit takes, and gives `argument`. The module is located in the source of
  # the input, or, without a location of its own, at the file of the unit that
  # imports it.
  gives =
    argument: definition:
    definition.value ? ${argument}
    && lib.any (directory: lib.hasPrefix "${directory}/" (toString definition.file)) (
      sources ++ [ "nix/layers/${layer}/${name}" ]
    );
  # The paths that `definitions`, of `dotfiles.<other>`, write outside the
  # places of the unit: in its own layer and the layers above, the entries but
  # its own; in a part of `dotfiles` that is no layer, all of it.
  inDotfiles =
    other: definitions:
    if lib.elem other below then
      [ ]
    else if lib.elem other layers then
      lib.remove entry (
        map (unit: [
          "dotfiles"
          other
          unit
        ]) (lib.attrNames (names definitions))
      )
    else
      [
        [
          "dotfiles"
          other
        ]
      ];
  # The paths that `definitions`, of a module of the unit, write outside the
  # places of the unit.
  strays =
    definitions:
    lib.concatLists (
      lib.mapAttrsToList (
        option: values:
        if option == "dotfiles" then
          lib.concatLists (lib.mapAttrsToList inDotfiles (names values))
        else
          lib.optional (!reaches option) [ option ]
      ) (names definitions)
    );
  # The switches in the entry of the unit `unit` of `other`, a layer whose
  # units others request, that the mechanism writes and the module of the
  # unit does not (`interface.nix`): `requestedBy` and `active`, the
  # `requests` of another unit, and, in a Feature or a Program, which
  # requests, `enable`, which a Host writes.
  mechanisms =
    other: unit:
    [
      "active"
      "requestedBy"
    ]
    ++ lib.optional (lib.elem layer requested) "enable"
    ++ lib.optional (other != layer || unit != name) "requests";
  # The switches that `definitions`, of a module of the unit, write in its own
  # entry and the entries of the layers below. The entries of its own layer
  # but its own are no places of the unit already.
  switches =
    definitions:
    lib.concatLists (
      lib.mapAttrsToList
        (
          other: entries:
          lib.concatLists (
            lib.mapAttrsToList (
              unit: values:
              map (option: [
                "dotfiles"
                other
                unit
                option
              ]) (lib.intersectLists (mechanisms other unit) (lib.attrNames (names values)))
            ) (lib.filterAttrs (unit: _: other != layer || unit == name) (names entries))
          )
        )
        (
          lib.filterAttrs (other: _: lib.elem other requested && (other == layer || lib.elem other below)) (
            names ((names definitions).dotfiles or [ ])
          )
        )
    );
  # What stops `module`, an attribute set, one message for each: a declaration
  # of an option outside the entry, and, in a Host or a Feature, a module that
  # it imports or disables.
  stops =
    module:
    let
      outside = lib.filter (path: entry == null || !lib.lists.hasPrefix entry path) (
        declared [ ] (module.options or { })
      );
      modules = lib.filter (key: module.${key} or [ ] != [ ]) [
        "disabledModules"
        "imports"
        "require"
      ];
    in
    lib.optional (outside != [ ])
      "${file} declares ${quote (map lib.showOption outside)}, but ${
        if entry == null then
          "a Host declares no option: it chooses what the machine uses, and passes its facts, in the entries of the layers below"
        else
          "a module of a unit declares options only in the entry of its unit, `${lib.showOption entry}`. An upstream module, which declares its own, goes in the `imports` of a Program or base"
      } (nix/loader/default.nix 4.1)."
    ++
      lib.optional (!upstream && modules != [ ])
        "${file} has ${quote modules}, but a Host and a Feature do not reach the upstream options, or the modules that declare them. They write the entries of the layers below, and a Program or base imports an upstream module (nix/loader/default.nix 4.2).";
  # `module`, an attribute set, which fails an assertion when it writes outside
  # the places of the unit, or writes a switch. What a module of a Program or
  # base writes is recorded, to find the values with more than one writer.
  keep =
    module:
    let
      stopped = stops module;
      definitions = written module;
      writes = strays definitions;
      switched = switches definitions;
    in
    lib.throwIf (stopped != [ ]) (lib.concatStringsSep "\n" stopped) (
      {
        imports = [
          (
            module
            // {
              _file = file;
              key = file;
            }
          )
        ]
        ++ lib.optional upstream writers.module;
        assertions = [
          {
            assertion = writes == [ ];
            message = "${file} writes ${quote (map lib.showOption writes)}, but a module of a unit writes only ${
              lib.optionalString (entry != null) "its own entry, `${lib.showOption entry}`, "
            }the entries of the layers below its own, and, in a Program or base, the upstream options (nix/loader/default.nix 4.1 and 4.2).";
          }
          {
            assertion = switched == [ ];
            message = "${file} writes ${quote (map lib.showOption switched)}, which the mechanism writes: a Host selects a unit, and a unit requests another in its own `requests` (nix/loader/default.nix 4.2).";
          }
        ];
      }
      // lib.optionalAttrs upstream {
        dotfiles.loader.writes = [ { inherit file definitions; } ];
      }
    );
  restrict =
    module:
    if lib.isFunction module then
      lib.mirrorFunctionArgs module (arguments: keep (module (give (lib.functionArgs module) arguments)))
    else if lib.isAttrs module then
      keep module
    else
      {
        _file = toString module;
        key = toString module;
        imports = [ (restrict (import module)) ];
      };
in
restrict
