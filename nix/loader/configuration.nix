# The rules that a module of a unit keeps in a configuration
# (docs/flake-modules.md 4.1 and 4.2). `layers.nix` puts them on each module
# that a file of a unit gives a class; a module of an exception keeps none
# (4.4).
#
# A module of a unit declares options only in the entry of its unit,
# `dotfiles.<layer>.<name>`; a declaration elsewhere stops the configuration
# (4.1). It writes its own entry, the entries of the layers below its own,
# and, in a Program or base, the upstream options, which are the options
# outside `dotfiles` (4.1 and 4.2). A write elsewhere is a failed assertion
# that names the file, not an error when the module is read: what a module
# writes below `dotfiles` may depend on the configuration, which is not there
# before every module is read. The rule reads the names below `mkIf`,
# `mkMerge` and `mkOverride`, as the module system pushes them down, without
# evaluating the conditions, so that a write that a condition turns off counts
# too.
#
# In the entries of the layers whose units others request, the mechanism
# writes the switches (`interface.nix`): what enables a unit is the selection
# of a Host, or the request of an active unit, which a unit writes in its own
# `requests` (4.2). So a module of a unit writes no `requestedBy` or `active`
# of an entry and no `requests` of another unit, and a module of a Feature or
# a Program writes no `enable` either, with a failed assertion of its own.
#
# Of the `config` that it gets, a module of a unit reads the entries of its
# own layer and the layers below, and, in a Program or base, the upstream
# options (4.2). The other places keep their names, but reading one stops the
# configuration, with an error that names the file.
#
# The rules read the module that the file gives, in each form of a module: a
# function, an attribute set, or a path, which they import at the key and the
# location that the module system would give it. They do not reach the
# modules in `imports`, which get all of `config`: an upstream module, which a
# unit imports, declares, writes and reads the upstream options, and is not
# told apart from a module that the file writes there.
#
# The module that the file gives is located at the file: its `_file` and its
# `key` are the file, as the module system locates a module that it reads
# from a file. What it imports is located elsewhere, so the old assembly
# stops its own rules at the same module (`nix/lib/layer-module.nix`).
{
  lib,
  layers,
  requested,
}:
let
  inherit (import ./file.nix { inherit lib; }) quote;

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
in
# The module `module`, which the file `file` gives a class of the unit `name`
# of `layer`, with the rules.
{
  file,
  layer,
  name,
}:
let
  entry = [
    "dotfiles"
    layer
    name
  ];
  # The layers below the layer of the unit.
  below = lib.drop (lib.lists.findFirstIndex (other: other == layer) null layers + 1) layers;
  # Whether the unit writes and reads the upstream options (4.1 and 4.2).
  upstream = lib.elem layer [
    "programs"
    "base"
  ];
  # `config` as a module of the unit reads it: the entries of its own layer and
  # the layers below, and, in a Program or base, the upstream options. The
  # other places keep their names, but reading one stops.
  view =
    config:
    lib.mapAttrs (
      option: value:
      if option == "dotfiles" then
        lib.mapAttrs (
          other: units:
          if other == layer || lib.elem other below then
            units
          else
            refuse [
              "dotfiles"
              other
            ]
        ) value
      else if upstream then
        value
      else
        refuse [ option ]
    ) config;
  # What reading `path` of `config`, a place that the unit does not read,
  # gives: an error that names the file.
  refuse =
    path:
    throw "${file} reads `${
      lib.showOption ([ "config" ] ++ path)
    }`, but a module of a unit reads only the entries of its own layer and the layers below, and, in a Program or base, the upstream options (docs/flake-modules.md 4.2).";
  # The paths that `definitions`, of `dotfiles.<other>`, write outside the
  # places of the unit: in its own layer and the layers above, the entries but
  # its own; in a part of `dotfiles` that is no layer, all of it.
  inDotfiles =
    other: definitions:
    if lib.elem other below then
      [ ]
    else if lib.elem other layers then
      map (unit: [
        "dotfiles"
        other
        unit
      ]) (lib.filter (unit: other != layer || unit != name) (lib.attrNames (names definitions)))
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
          lib.optional (!upstream) [ option ]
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
  # `module`, an attribute set, which stops when it declares an option outside
  # the entry, and fails an assertion when it writes outside the places of the
  # unit, or writes a switch.
  keep =
    module:
    let
      outside = lib.filter (path: !lib.lists.hasPrefix entry path) (declared [ ] (module.options or { }));
      writes = strays (written module);
      switched = switches (written module);
    in
    lib.throwIf (outside != [ ])
      "${file} declares ${quote (map lib.showOption outside)}, but a module of a unit declares options only in the entry of its unit, `${lib.showOption entry}`. An upstream module, which declares its own, goes in `imports` (docs/flake-modules.md 4.1)."
      {
        imports = [
          (
            module
            // {
              _file = file;
              key = file;
            }
          )
        ];
        assertions = [
          {
            assertion = writes == [ ];
            message = "${file} writes ${quote (map lib.showOption writes)}, but a module of a unit writes only its own entry, `${lib.showOption entry}`, the entries of the layers below its own, and, in a Program or base, the upstream options (docs/flake-modules.md 4.1 and 4.2).";
          }
          {
            assertion = switched == [ ];
            message = "${file} writes ${quote (map lib.showOption switched)}, which the mechanism writes: a Host selects a unit, and a unit requests another in its own `requests` (docs/flake-modules.md 4.2).";
          }
        ];
      };
  restrict =
    module:
    if lib.isFunction module then
      lib.mirrorFunctionArgs module (
        arguments: keep (module (arguments // { config = view arguments.config; }))
      )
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
