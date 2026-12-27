# The writers of the upstream options in a configuration: a value that does
# not merge, such as a boolean or a string, has one, a file of the Programs and
# base (nix/loader/default.nix 4.1).
#
# `configuration.nix` records the definitions of each module that a file of a
# Program or a base unit gives in `dotfiles.loader.writes`, and puts `module`
# beside it. `writes` follows the definitions through the declared options and
# their types, down to the values that do not merge: a list, lines or a module
# combines the definitions, and each key of an attribute set is a value of its
# own. A definition under a `mkIf` whose condition is false is not counted, so
# a Provider that is not selected writes nothing. Every priority counts: a
# `mkDefault` that another file overrides is still a second writer. A type that
# is not known here is one value, and a definition that is not an attribute
# set, such as a function in a submodule, is not followed.
{ lib }:
let
  inherit (import ./file.nix { inherit lib; }) quote;

  # The values inside `mkMerge`, `mkOrder`, `mkOverride` and the `mkIf` whose
  # condition holds.
  open =
    value:
    let
      type = value._type or null;
    in
    if type == "merge" then
      lib.concatMap open value.contents
    else if type == "if" then
      lib.optionals value.condition (open value.content)
    else if type == "order" || type == "override" then
      open value.content
    else
      [ value ];

  isSet = value: lib.isAttrs value && !lib.isDerivation value;
  sets = value: lib.filter isSet (open value);

  # The paths below `path` that `value` writes, where `tree` holds the
  # declared options.
  inTree =
    tree: path: value:
    let
      freeform = tree._module.freeformType.value or null;
    in
    lib.concatMap (
      set:
      lib.concatMap (
        name:
        let
          node = tree.${name} or null;
          child = path ++ [ name ];
        in
        if name == "_module" then
          [ ]
        else if node == null then
          # An undeclared name belongs to the freeform type, if any; the
          # module system reports the others.
          lib.optionals (freeform != null) (inType freeform path { ${name} = set.${name}; })
        else if lib.isOption node then
          inType node.type child set.${name}
        else
          inTree node child set.${name}
      ) (lib.attrNames set)
    ) (sets value);

  # The paths below `path` that `value` writes, where `type` is its type.
  inType =
    type: path: value:
    let
      name = type.name or null;
      nested = type.nestedTypes or { };
      each = f: lib.concatMap f (open value);
      keys =
        elemType: set:
        lib.concatMap (key: inType elemType (path ++ [ key ]) set.${key}) (lib.attrNames set);
    in
    if
      lib.elem name [
        "listOf"
        "separatedString"
        "deferredModule"
      ]
    then
      # Every definition is kept.
      [ ]
    else if name == "attrsOf" || name == "lazyAttrsOf" then
      each (set: if isSet set then keys nested.elemType set else [ path ])
    else if name == "submodule" then
      inTree (type.getSubOptions path) path value
    else if name == "nullOr" then
      each (set: if set == null then [ path ] else inType nested.elemType path set)
    else if name == "either" then
      each (set: inType (if nested.left.check set then nested.left else nested.right) path set)
    else if name == "coercedTo" then
      each (set: if nested.finalType.check set then inType nested.finalType path set else [ path ])
    else if name == "anything" then
      each (set: if isSet set then keys type set else [ path ])
    else if name == "attrs" then
      # A later definition replaces each key.
      each (set: if isSet set then map (key: path ++ [ key ]) (lib.attrNames set) else [ path ])
    else
      each (_: [ path ]);

  # The paths outside `dotfiles` that `definitions`, those of one module, write.
  writes =
    options: definitions:
    lib.unique (
      lib.concatMap (set: inTree options [ ] (removeAttrs set [ "dotfiles" ])) (
        lib.concatMap sets definitions
      )
    );
in
{
  inherit writes;

  # Declares the record, and fails an assertion for each value that more than
  # one file writes. The module system loads it once, by its key.
  module =
    { options, config, ... }:
    let
      # The files that write each path.
      writers = lib.zipAttrs (
        map (
          { file, definitions }:
          lib.listToAttrs (
            map (path: lib.nameValuePair (lib.showOption path) file) (writes options definitions)
          )
        ) config.dotfiles.loader.writes
      );
    in
    {
      _file = "the writers of the upstream options (nix/loader/writers.nix)";
      key = "nix/loader/writers.nix";
      options.dotfiles.loader.writes = lib.mkOption {
        type = lib.types.listOf lib.types.raw;
        default = [ ];
        internal = true;
        description = "What each file of a Program or a base unit writes, as { file, definitions }, which the mechanism records.";
      };
      config.assertions = lib.mapAttrsToList (path: files: {
        assertion = lib.length files == 1;
        message = "`${path}` is written by ${quote (lib.naturalSort files)}, but a value of an upstream option that does not merge has one writer: one file of the Programs and base (nix/loader/default.nix 4.1).";
      }) writers;
    };
}
