# Wraps a module of the Feature layer. A Feature asks for a Program or another
# Feature with a reason in `requestedBy`, so these two writes become failed
# assertions that name the file and the option:
#
# - `enable` of a Program or Feature, which only Hosts write.
# - `requestedBy` at another priority, which can drop the requests of other
#   Features.
#
# The definitions are read without evaluating the conditions around them. A
# write under `mkIf false`, or one that loses to a Host's value, is reported
# too. For the same reason, the text of a request has to evaluate while its
# condition is false.
#
# The wrapped module takes the place of the original in the import tree, and
# its `imports` are wrapped too. A file keeps the key that the module system
# gives it, so a file that is also imported without the wrapping is loaded
# once.
{ lib }:
let
  # What a definition holds inside `mkIf`, `mkMerge`, `mkOrder` and
  # `mkOverride`. `overridden` records that a `mkOverride` was passed.
  open =
    definition:
    let
      inherit (definition) value;
      type = value._type or null;
      inside = changes: open (definition // changes);
    in
    if type == "merge" then
      lib.concatMap (value: inside { inherit value; }) value.contents
    else if type == "if" || type == "order" then
      inside { value = value.content; }
    else if type == "override" then
      inside {
        value = value.content;
        overridden = true;
      }
    else
      [ definition ];

  # The definitions at the paths below `definition` that match `pattern`, in
  # which null stands for every name.
  find =
    pattern: definition:
    lib.concatMap (
      found:
      let
        inherit (found) value;
        step = lib.head pattern;
        names =
          if step == null then
            lib.optionals (lib.isAttrs value) (lib.attrNames value)
          else
            lib.optional (value ? ${step}) step;
      in
      if pattern == [ ] then
        [ found ]
      else
        lib.concatMap (
          name:
          find (lib.tail pattern) (
            found
            // {
              path = found.path ++ [ name ];
              value = value.${name};
            }
          )
        ) names
    ) (open definition);

  # The forbidden writes to one Program or Feature.
  violationsOf =
    entry:
    let
      overridden = lib.concatMap (
        table:
        if table.overridden then
          [ table ]
        else
          lib.filter (request: request.overridden) (find [ null ] table)
      ) (find [ "requestedBy" ] entry);
    in
    lib.optional (entry.value ? enable)
      "${lib.showOption (entry.path ++ [ "enable" ])} is written; add a reason to requestedBy instead"
    ++ map (request: "${lib.showOption request.path} is written at another priority") overridden;

  violations =
    config:
    let
      entries =
        kind:
        find [ "dotfiles" kind null ] {
          path = [ ];
          value = config;
          overridden = false;
        };
    in
    lib.concatMap violationsOf (entries "programs" ++ entries "features");

  # `location` holds the `_file` and the `key` of a module that sets none.
  restrict =
    location: module:
    let
      explicit = module ? config || module ? options;
      config =
        if explicit then
          module.config or { }
        else
          removeAttrs module [
            "_class"
            "_file"
            "key"
            "disabledModules"
            "imports"
            "freeformType"
          ];
      file = toString (module._file or location._file);
    in
    location
    // (if explicit then module else removeAttrs module (lib.attrNames config))
    // {
      imports = map (wrap file) (module.imports or [ ]);
      config = lib.mkMerge [
        config
        {
          assertions = map (violation: {
            assertion = false;
            message = "Feature module '${file}': ${violation}.";
          }) (violations config);
        }
      ];
    };

  # `importer` is the location of a module that is not a file.
  wrap =
    importer: module:
    let
      isFile = lib.isPath module || lib.isString module;
      path = toString module;
      location =
        if isFile then
          {
            _file = path;
            key = path;
          }
        else
          { _file = importer; };
      content = if isFile then import module else module;
    in
    if lib.isFunction content then
      lib.setFunctionArgs (args: restrict location (content args)) (lib.functionArgs content)
    else
      restrict location content;
in
wrap "<unknown-file>"
