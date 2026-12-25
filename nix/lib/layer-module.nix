# Wraps the modules of the Feature, Program and base layers, so that a module
# that breaks a rule of its layer stops the evaluation. Each value has one
# owner, and the dependencies go one way: from Hosts to Features, to Programs,
# to the upstream options. The rules:
#
# - A Feature does not write `enable`, and does not change the priority of
#   `requestedBy`. Outside `dotfiles`, it reads nothing, and writes only its
#   reports and lists of packages.
# - A Program does not read, write or declare Features, and does not read or
#   write another Program.
# - A base module does the same as a Program without an entry of its own.
# - Among the Program and base modules, a value outside `dotfiles` that does
#   not merge has one writer (`upstream-writers.nix`).
#
# A forbidden write becomes a failed assertion that names the file and the
# option. The definitions are read without evaluating the conditions around
# them, so a write under `mkIf false`, or one that loses to a Host's value, is
# reported too. For the same reason, the text of a request has to evaluate
# while its condition is false.
#
# A forbidden read throws an error that names the file: the module gets a
# `config` in which the forbidden parts are errors.
#
# The wrapped module takes the place of the original in the import tree, and
# its `imports` are wrapped too. A file keeps the key that the module system
# gives it, so a file that is also imported without the wrapping is loaded
# once.
#
# The `imports` of the module that a file of a unit gives are not wrapped.
# The mechanism locates that module at its file, below `nix/layers/`
# (`nix/loader/configuration.nix`), and a unit imports its upstream modules
# there. An upstream module is not a writer, and the rules of the mechanism do
# not reach it either (docs/flake-modules.md 4.1).
{ lib }:
let
  upstreamWriters = import ./upstream-writers.nix { inherit lib; };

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

  definitions =
    pattern: config:
    find pattern {
      path = [ ];
      value = config;
      overridden = false;
    };
  entries =
    config:
    definitions [ "dotfiles" "programs" null ] config
    ++ definitions [ "dotfiles" "features" null ] config;

  # Writes to one Program or Feature that a Feature leaves to the Host, or that
  # can drop the requests of other Features.
  requestViolations =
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

  # The options outside `dotfiles` that `config` writes, with their first two
  # names.
  upstreamWrites =
    config:
    lib.unique (
      lib.concatMap (
        { path, value, ... }:
        map lib.showOption (
          if lib.isAttrs value then map (name: path ++ [ name ]) (lib.attrNames value) else [ path ]
        )
      ) (lib.filter (group: group.path != [ "dotfiles" ]) (definitions [ null ] config))
    );
  featureUpstream = [
    "assertions"
    "environment.systemPackages"
    "home.packages"
    "warnings"
  ];

  # `values` with an error in place of each one that `allowed` rejects by name.
  restrictNames =
    allowed: error: values:
    lib.mapAttrs (name: value: if allowed name then value else throw (error name)) values;

  # The layers. `name` and `reads` appear in reports. `arguments` gives the
  # arguments that a module gets, and `violations` the forbidden parts of its
  # `options` and `config`.
  feature = {
    name = "Feature";
    reads = "a Feature reads only dotfiles";
    arguments =
      error: args:
      args
      // {
        config = restrictNames (name: name == "dotfiles") (name: error "config.${name}") args.config;
      }
      # The system's configuration in a Home that the system embeds.
      // lib.mapAttrs (name: _: throw (error name)) (
        builtins.intersectAttrs {
          osConfig = null;
          nixosConfig = null;
          darwinConfig = null;
        } args
      );
    violations =
      { config, ... }:
      lib.concatMap requestViolations (entries config)
      ++ map (option: "${option} is written; move it to a Program or to base") (
        lib.subtractLists featureUpstream (upstreamWrites config)
      );
  };
  # A Program with the entry `own`, or base, which has none.
  foundation =
    {
      name,
      reads,
      own ? null,
    }:
    {
      inherit name reads;
      # `upstream-writers.nix` compares what these modules write.
      records = true;
      arguments =
        error: args:
        let
          inherit (args.config) dotfiles;
          restrict = kind: allowed: restrictNames allowed (name: error "dotfiles.${kind}.${name}");
        in
        args
        // {
          config = args.config // {
            dotfiles =
              dotfiles
              // lib.optionalAttrs (dotfiles ? features) {
                features = restrict "features" (_: false) dotfiles.features;
              }
              // lib.optionalAttrs (dotfiles ? programs) {
                programs = restrict "programs" (name: name == own) dotfiles.programs;
              };
          };
        };
      violations =
        { options, config, ... }:
        map (name: "dotfiles.features.${name} is declared") (
          lib.attrNames (options.dotfiles.features or { })
        )
        ++ map (entry: "${lib.showOption entry.path} is written; only Hosts and Features write it") (
          lib.filter (
            entry:
            entry.path != [
              "dotfiles"
              "programs"
              own
            ]
          ) (entries config)
        );
    };

  wrapLayer =
    layer:
    let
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
          # Whether `module` is the module that a file of a unit gives.
          ofUnit = lib.hasPrefix "nix/layers/" (toString (module.key or ""));
        in
        location
        // (if explicit then module else removeAttrs module (lib.attrNames config))
        // {
          imports =
            (if ofUnit then module.imports or [ ] else map (wrap file) (module.imports or [ ]))
            # It compares the definitions that are recorded below.
            ++ lib.optional (layer.records or false) upstreamWriters.module;
          config = lib.mkMerge [
            config
            {
              assertions =
                map
                  (violation: {
                    assertion = false;
                    message = "${layer.name} module '${file}': ${violation}.";
                  })
                  (
                    layer.violations {
                      inherit config;
                      options = module.options or { };
                    }
                  );
            }
            (lib.optionalAttrs (layer.records or false) {
              dotfiles.meta.upstreamWrites = [
                {
                  layer = layer.name;
                  inherit file;
                  definitions = config;
                }
              ];
            })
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
          arguments = layer.arguments (
            what: "${layer.name} module '${location._file}' reads ${what}; ${layer.reads}."
          );
        in
        if lib.isFunction content then
          lib.setFunctionArgs (args: restrict location (content (arguments args))) (lib.functionArgs content)
        else
          restrict location content;
    in
    wrap "<unknown-file>";
in
{
  feature = wrapLayer feature;
  # The wrapping for the Program `dotfiles.programs.<own>`.
  program =
    own:
    wrapLayer (foundation {
      inherit own;
      name = "Program";
      reads = "a Program reads no Feature and no other Program";
    });
  base = wrapLayer (foundation {
    name = "base";
    reads = "base reads no Feature and no Program";
  });
}
