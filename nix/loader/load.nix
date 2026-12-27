# The core of the mechanism (nix/loader/default.nix 3). It takes the `.nix`
# files that the mechanism reads as values, so that its tests can give it
# fake ones, the inputs of the flake, and `reports`, the paths of the reports
# of the deployments that there are, and returns a module of the flake side.
# `assembly.nix` makes the configurations of the units, and `outputs.nix`
# collects the outputs of the flake.
#
# `entries` holds one entry for each `.nix` file, by its path below `nix/`:
# { file, value }, where `file` names it in messages and `value` is what it
# evaluates to. The files below `layers/` are the units (`layers.nix`), and
# those below `exception/` the exceptions (`exception.nix`), whose files join
# the units'. `library/<name>.nix`, and every `.nix` file below
# `library/<name>/`, writes `library.<name>`: functions and values that are no
# unit's knowledge. It gets `lib`, and `config` with only `library`, since the
# library depends on no unit (4.2). A file of `library/tests/` writes the test
# that it is named after, `library.tests.<test>`, so that the names of the
# tests are known without reading them, as those of the units (`layers.nix`).
#
# How a file is read is in `file.nix`: the arguments that it gets (4.3), and
# the option that it writes, which its path names (4.1). A file is read when
# its option is used, so a file that does not evaluate, or that breaks a
# rule, stops only the evaluations that use it (4.3).
{ lib }:
{
  entries,
  inputs,
  reports,
}:
let
  inherit (import ./file.nix { inherit lib; }) call returns;

  # The entries of the files below `directory/`.
  below = directory: lib.filterAttrs (path: _: lib.hasPrefix "${directory}/" path) entries;

  exception = import ./exception.nix { inherit lib; } {
    entries = below "exception";
    inherit inputs;
  };

  layers = import ./layers.nix { inherit lib; } {
    entries =
      lib.mapAttrsToList (path: entry: entry // { inherit path; }) (below "layers") ++ exception.layers;
    inherit inputs;
  };

  # The path of the option that the library file at `path` writes.
  libraryOption =
    path:
    let
      parts = lib.splitString "/" (lib.removeSuffix ".nix" path);
      entry = lib.take 2 parts;
    in
    entry ++ lib.optional (isTest entry) (lib.last parts);
  isTest = option: lib.elemAt option 1 == "tests";

  # The module of the library file at `path`.
  libraryModule =
    path: entry:
    let
      option = libraryOption path;
    in
    { config, ... }:
    lib.setAttrByPath option (
      returns entry.file option (
        call entry.file {
          inherit lib;
          config = { inherit (config) library; };
        } entry.value
      )
    )
    // {
      _file = entry.file;
    };
in
{
  imports = lib.mapAttrsToList libraryModule (below "library") ++ [
    layers.module
    exception.module
    (import ./assembly.nix { inherit lib; } { inherit inputs reports; })
    (import ./outputs.nix { inherit lib; } {
      inherit (layers) items;
      libraryTests = map lib.last (
        lib.filter isTest (map libraryOption (lib.attrNames (below "library")))
      );
    })
    {
      _file = ./load.nix;
      options.library = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.lazyAttrsOf lib.types.raw);
        default = { };
        description = "Functions and values that are no unit's knowledge and do not change with the configuration, by entry (nix/loader/default.nix 3). The files of an entry merge key by key.";
      };
    }
  ];
}
