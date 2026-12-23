# Reads the `.nix` files of `nix/library/` below `root`, the repository, and
# returns the module of the flake side that `load.nix` makes of them.
#
# Each entry of the library, a file or a directory, is copied to the store on
# its own, and its files are read from the copy, so that a path in them
# reaches nothing outside the entry (docs/flake-modules.md 4.3).
{ lib }:
{ root }:
let
  load = import ./load.nix { inherit lib; };
  library = root + "/nix/library";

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
  paths = lib.optionals (builtins.pathExists library) (files library);

  # Each entry of the library, a file or a directory, copied to the store on
  # its own.
  copies = lib.genAttrs (lib.unique (map (path: lib.head (lib.splitString "/" path)) paths)) (
    holder:
    builtins.path {
      path = library + "/${holder}";
      name = "library-${lib.removeSuffix ".nix" holder}";
    }
  );
  read =
    path:
    let
      parts = lib.splitString "/" path;
      copy = copies.${lib.head parts};
    in
    import (
      if lib.length parts == 1 then copy else "${copy}/${lib.concatStringsSep "/" (lib.tail parts)}"
    );
in
load {
  entries = lib.listToAttrs (
    map (
      path:
      lib.nameValuePair "library/${path}" {
        file = "nix/library/${path}";
        value = read path;
      }
    ) paths
  );
}
