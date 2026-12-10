# Stops a value outside `dotfiles` that does not merge when more than one
# module of the Program and base layers writes it. The rule is in
# `docs/superpowers/specs/2026-12-03-structural-consistency-design.md`
# ("上流の値の書き手").
#
# `layer-module.nix` records the definitions of each Program and base module
# in `dotfiles.meta.upstreamWrites`, and imports `module` from each of them.
# `writes` follows the definitions of one module through the declared options
# and their types, down to the values that do not merge: a list, lines or a
# module combines the definitions, and each key of an attribute set is a
# value of its own. A definition under a `mkIf` whose condition is false is
# not counted, so a Provider that is not selected writes nothing. Every
# priority counts: a `mkDefault` that another module overrides is still a
# second writer. A type that is not known here is one value, and a definition
# that is not an attribute set, such as a function in a submodule, is not
# followed. A file is one writer.
{ lib }:
let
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

  # The paths outside `dotfiles` that the definitions of one module write.
  writes =
    options: definitions:
    lib.unique (
      lib.concatMap (set: inTree options [ ] (removeAttrs set [ "dotfiles" ])) (sets definitions)
    );

  # The written paths with more than one module, as { option, modules }.
  duplicates =
    options: records:
    let
      written = lib.concatMap (
        record:
        map (path: {
          option = lib.showOption path;
          module = "${record.layer} module '${record.file}'";
        }) (writes options record.definitions)
      ) records;
    in
    lib.filter (entry: lib.length entry.modules > 1) (
      lib.mapAttrsToList (option: entries: {
        inherit option;
        modules = lib.sort lib.lessThan (lib.unique (map (entry: entry.module) entries));
      }) (builtins.groupBy (entry: entry.option) written)
    );
in
{
  inherit writes;

  # Declares the record, and stops each value with more than one writer. The
  # module system loads it once, by its key.
  module =
    { options, config, ... }:
    {
      key = toString ./upstream-writers.nix;
      _file = toString ./upstream-writers.nix;
      options.dotfiles.meta.upstreamWrites = lib.mkOption {
        type = lib.types.listOf lib.types.raw;
        default = [ ];
        internal = true;
        visible = false;
        description = "The definitions of the Program and base modules, which `layer-module.nix` records.";
      };
      config.assertions = map (entry: {
        assertion = false;
        message = "${entry.option} is written by ${lib.concatStringsSep " and " entry.modules}; a value that does not merge has one owner.";
      }) (duplicates options config.dotfiles.meta.upstreamWrites);
    };
}
