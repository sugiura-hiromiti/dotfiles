# The core of the mechanism (docs/flake-modules.md 3). It takes the `.nix`
# files that the mechanism reads as values, so that its tests can give it
# fake ones, the inputs of the flake, and `reports`, the paths of the reports
# of the deployments that there are, and returns a module of the flake side.
# `assembly.nix` makes the configurations of the units.
#
# `entries` holds one entry for each `.nix` file, by its path below `nix/`:
# { file, value }, where `file` names it in messages and `value` is what it
# evaluates to. The files below `layers/` are the units (`layers.nix`), and
# those below `exception/` the exceptions (`exception.nix`), whose files join
# the units'. `library/<name>.nix`, and every `.nix` file below
# `library/<name>/`, writes `library.<name>`: functions and values that are no
# unit's knowledge. It gets `lib`, and `config` with only `library`, since the
# library depends on no unit (4.2).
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

  # The name of the library entry that the file at `path` writes.
  libraryName =
    path:
    let
      parts = lib.splitString "/" path;
    in
    if lib.length parts == 2 then lib.removeSuffix ".nix" (lib.last parts) else lib.elemAt parts 1;

  # The module of the library file at `path`.
  libraryModule =
    path: entry:
    let
      name = libraryName path;
    in
    { config, ... }:
    {
      _file = entry.file;
      library.${name} = returns entry.file [ "library" name ] (
        call entry.file {
          inherit lib;
          config = { inherit (config) library; };
        } entry.value
      );
    };
in
{
  imports = lib.mapAttrsToList libraryModule (below "library") ++ [
    (import ./layers.nix { inherit lib; } {
      entries =
        lib.mapAttrsToList (path: entry: entry // { inherit path; }) (below "layers") ++ exception.layers;
      inherit inputs;
    })
    exception.module
    (import ./assembly.nix { inherit lib; } { inherit inputs reports; })
    {
      _file = ./load.nix;
      options.library = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.lazyAttrsOf lib.types.raw);
        default = { };
        description = "Functions and values that are no unit's knowledge and do not change with the configuration, by entry (docs/flake-modules.md 3). The files of an entry merge key by key.";
      };
    }
  ];
}
