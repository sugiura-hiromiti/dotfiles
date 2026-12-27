# The exceptions (nix/loader/default.nix 4.4): what is not a rule, such as a
# temporary measure or a trial, kept apart from the body, which does not read
# them. It takes the entries of the `.nix` files below `exception/`, as
# `load.nix` does, and the inputs of the flake.
#
# An exception is the directory `exception/<name>/`. Its `exception.nix`
# writes `exception.<name>`: `reason`, and `reviewBy`, the date by which to
# review the exception, YYYYMMDD. It gets `lib`. Each other `.nix` file of the
# exception is a file of the layers at the path that it has below the
# exception (`layers.nix`): below its `layers/`, it writes the option of a
# unit, as the file at the same path below `nix/` does, and the rules of the
# body do not reach what it holds.
#
# What an exception writes stops, as an error does, only the evaluations that
# use it: when the exception has no `exception.nix`, when that is wrong, or
# when the flake changed after `reviewBy`. The day of the change is that of
# `self.lastModifiedDate`, since a pure evaluation has no clock, so how the
# flake is read may shift it.
{ lib }:
{ entries, inputs }:
let
  inherit (import ./file.nix { inherit lib; }) call returns;

  parts = lib.splitString "/";
  # Whether the file at `path` is the entry of its exception.
  isEntry = path: lib.length (parts path) == 3 && lib.last (parts path) == "exception.nix";
  # The exceptions that have an entry.
  entered = map (path: lib.elemAt (parts path) 1) (lib.filter isEntry (lib.attrNames entries));
  # The day that the flake changed, YYYYMMDD: a pure evaluation has no clock.
  today = builtins.substring 0 8 inputs.self.lastModifiedDate;

  # `value`, which the file `file` of the exception `name` gives an option,
  # unless the exception stops it. Its error names what stopped, why, and what
  # to do next, since it may stop on a machine that the exception does not
  # concern.
  guard =
    name: file: config: value:
    if !(lib.elem name entered) then
      throw "${file} is not read: the exception `nix/exception/${name}` has no `exception.nix`, which writes `exception.${name}` with `reason` and `reviewBy` (nix/loader/default.nix 4.4)."
    else
      let
        exception = config.exception.${name};
      in
      builtins.seq exception.reason (
        if today > exception.reviewBy then
          throw "${file} is not read: the exception `nix/exception/${name}` was to be reviewed by ${exception.reviewBy}, and the flake changed on ${today}. Its reason: ${exception.reason}\nNext: report it to the user, who decides whether to remove the exception, to move what it does into the rules, or to extend its `reviewBy`. Do not extend it, or make it anew, on your own (nix/loader/default.nix 4.4)."
        else
          value
      );

  # The module of the entry of an exception, at `path`.
  entryModule =
    path: entry:
    let
      name = lib.elemAt (parts path) 1;
    in
    {
      _file = entry.file;
      exception.${name} = returns entry.file [ "exception" name ] (
        call entry.file { inherit lib; } entry.value
      );
    };
in
{
  # The other files, as entries of `layers.nix`: each at its path below the
  # exception, with the guard of the exception.
  layers = lib.mapAttrsToList (
    path: entry:
    entry
    // {
      path = lib.concatStringsSep "/" (lib.drop 2 (parts path));
      guard = guard (lib.elemAt (parts path) 1) entry.file;
    }
  ) (lib.filterAttrs (path: _: !isEntry path) entries);

  module = {
    imports = lib.mapAttrsToList entryModule (lib.filterAttrs (path: _: isEntry path) entries) ++ [
      {
        _file = ./exception.nix;
        options.exception = lib.mkOption {
          type = lib.types.lazyAttrsOf (
            lib.types.submodule {
              options = {
                reason = lib.mkOption {
                  type = lib.types.nonEmptyStr;
                  description = "Why the exception exists.";
                };
                reviewBy = lib.mkOption {
                  type = lib.types.strMatching "[0-9]{8}";
                  description = "The date, YYYYMMDD, by which to review the exception.";
                };
              };
            }
          );
          default = { };
          description = "The exceptions, by name (nix/loader/default.nix 4.4). The body does not read them.";
        };
      }
    ];
  };
}
