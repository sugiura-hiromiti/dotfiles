# Makes the checks of the hand-written tests from their directories, as
# `nix/checks.nix` describes. The rule is in
# `docs/superpowers/specs/2026-12-03-structural-consistency-design.md`
# ("テストの置き場所・登録・名前").
#
# Each `.nix` file directly in the directory of a group is a check named
# `<group>-<file name>`. The other files and the subdirectories are helpers.
# A check whose name ends in `-vm` is a VM test. Each file is a function,
# which gets the attributes of `args` that it names.
#
# The `.nix` files of a group, helpers included, do not name a path in its
# `forbidden` directories. Each relative path that goes up (`../`) counts,
# even in a string or a comment; a check of a group that names one throws.
{ lib }:
{
  # The repository, which the messages show paths from.
  root,
  # <group> = { directory; forbidden ? [ ]; }
  groups,
  args,
}:
let
  call =
    file:
    let
      test = import file;
    in
    test (builtins.intersectAttrs (builtins.functionArgs test) args);
  show = path: lib.removePrefix "./" (lib.path.removePrefix root path);
  # The relative paths that go up from `file`, resolved against its directory.
  upwardPaths =
    file:
    map (match: dirOf file + "/${builtins.head match}") (
      lib.filter lib.isList (
        builtins.split "((\\.\\./)+[A-Za-z0-9._+-]+(/[A-Za-z0-9._+-]+)*)" (builtins.readFile file)
      )
    );
  violations =
    group:
    lib.concatMap
      (
        file:
        map (path: "${show file} names ${show path}") (
          lib.filter (path: lib.any (directory: lib.path.hasPrefix directory path) group.forbidden or [ ]) (
            upwardPaths file
          )
        )
      )
      (
        lib.filter (file: lib.hasSuffix ".nix" (toString file)) (
          lib.filesystem.listFilesRecursive group.directory
        )
      );
  inGroup =
    name: group:
    let
      found = violations group;
      guard =
        check:
        if found == [ ] then
          check
        else
          throw "The ${name} tests do not name ${
            lib.concatMapStringsSep " or " show group.forbidden
          }: ${lib.concatStringsSep "; " found}.";
    in
    lib.mapAttrs'
      (
        fileName: _:
        lib.nameValuePair "${name}-${lib.removeSuffix ".nix" fileName}" (
          guard (call (group.directory + "/${fileName}"))
        )
      )
      (
        lib.filterAttrs (fileName: type: type == "regular" && lib.hasSuffix ".nix" fileName) (
          builtins.readDir group.directory
        )
      );
  checks = lib.concatMapAttrs inGroup groups;
  isVm = name: lib.hasSuffix "-vm" name;
in
{
  nonVm = lib.filterAttrs (name: _: !isVm name) checks;
  vm = lib.filterAttrs (name: _: isVm name) checks;
}
