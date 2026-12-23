# The core of the mechanism (docs/flake-modules.md 3). It takes the `.nix`
# files that the mechanism reads as values, so that its tests can give it
# fake ones, and returns a module of the flake side.
#
# `entries` holds one entry for each `.nix` file, by its path below `nix/`:
# { file, value }, where `file` names it in messages and `value` is what it
# evaluates to. `library/<name>.nix`, and every `.nix` file below
# `library/<name>/`, writes `library.<name>`: functions and values that are
# no unit's knowledge. It gets `lib`, and `config` with only `library`, since
# the library depends on no unit (4.2).
#
# A file gets only the arguments that it names; naming another one stops it,
# even with a default (4.3). The option that a file writes comes from its
# path, and what the file returns holds nothing else (4.1). A file is read
# when its option is used, so a file that does not evaluate, or that breaks a
# rule, stops only the evaluations that use it (4.3).
{ lib }:
{ entries }:
let
  quote = names: lib.concatMapStringsSep ", " (name: "`${name}`") names;

  # The name of the library entry that the file at `path` writes.
  libraryName =
    path:
    let
      parts = lib.splitString "/" path;
    in
    if lib.length parts == 2 then lib.removeSuffix ".nix" (lib.last parts) else lib.elemAt parts 1;

  # `value` applied to the arguments that it names, out of `available`.
  call =
    file: available: value:
    if lib.isFunction value then
      let
        asked = lib.functionArgs value;
        refused = lib.attrNames (removeAttrs asked (lib.attrNames available));
      in
      if refused != [ ] then
        throw "${file} asks for ${quote refused}, which it does not get. It gets ${quote (lib.attrNames available)} (docs/flake-modules.md 4.3)."
      else
        value (builtins.intersectAttrs asked available)
    else
      value;

  # The value at `path` in `value`, which holds nothing else.
  returns =
    file: path: value:
    let
      step =
        state: key:
        let
          names = if lib.isAttrs state.value then lib.attrNames state.value else [ ];
          other = lib.remove key names;
        in
        if other != [ ] || !(state.value ? ${key}) then
          throw "${file} writes ${
            if other == [ ] then
              "nothing"
            else
              quote (map (name: lib.showOption (state.done ++ [ name ])) other)
          }, but a file writes only the option that its path names: `${lib.showOption path}` (docs/flake-modules.md 4.1)."
        else
          {
            done = state.done ++ [ key ];
            value = state.value.${key};
          };
    in
    (lib.foldl' step {
      done = [ ];
      inherit value;
    } path).value;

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
  imports = lib.mapAttrsToList libraryModule entries ++ [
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
