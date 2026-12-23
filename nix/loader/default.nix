# Reads the `.nix` files of `nix/library/`, `nix/layers/` and `nix/exception/`
# below `root`, the repository, and returns the module of the flake side that
# `load.nix` makes of them and of `inputs`, the inputs of the flake.
#
# Each entry of the library, a file or a directory, and each unit, the
# directory `nix/layers/<layer>/<name>/`, is copied to the store on its own,
# and its files are read from the copy, so that a path in them reaches
# nothing outside it (docs/flake-modules.md 4.3). So is each exception,
# `nix/exception/<name>/`: it reads the body through `config`.
{ lib }:
{
  root,
  inputs ? { },
}:
let
  load = import ./load.nix { inherit lib; };

  # The `.nix` files below `directory`, by their paths relative to it.
  files =
    directory:
    lib.concatLists (
      lib.mapAttrsToList (
        name: type:
        if type == "directory" then
          map (path: "${name}/${path}") (files (directory + "/${name}"))
        else
          lib.optional (lib.hasSuffix ".nix" name) name
      ) (builtins.readDir directory)
    );

  # The entries of the `.nix` files of `nix/<part>/`, by their paths below
  # `nix/`. Each file is read from a copy of what holds it: the first `depth`
  # parts of its path, a file or a directory.
  read =
    part: depth:
    let
      directory = root + "/nix/${part}";
      paths = lib.optionals (builtins.pathExists directory) (files directory);
      holder = path: lib.concatStringsSep "/" (lib.take depth (lib.splitString "/" path));
      copies = lib.genAttrs (lib.unique (map holder paths)) (
        held:
        builtins.path {
          path = directory + "/${held}";
          name = lib.concatStringsSep "-" ([ part ] ++ lib.splitString "/" (lib.removeSuffix ".nix" held));
        }
      );
    in
    lib.listToAttrs (
      map (
        path:
        lib.nameValuePair "${part}/${path}" {
          file = "nix/${part}/${path}";
          value = import "${copies.${holder path}}${lib.removePrefix (holder path) path}";
        }
      ) paths
    );
in
load {
  inherit inputs;
  entries = read "library" 1 // read "layers" 2 // read "exception" 1;
}
