# Makes the checks of the hand-written tests from their directories, as
# `nix/checks.nix` describes. The rule is in
# `docs/superpowers/specs/2026-12-03-structural-consistency-design.md`
# ("テストの置き場所・登録・名前").
#
# Each `.nix` file directly in a directory is a check named
# `<group>-<file name>`, where `directories` maps the group to the directory.
# The other files and the subdirectories are helpers. A check whose name ends
# in `-vm` is a VM test. Each file is a function, which gets the attributes of
# `args` that it names.
{ lib }:
{ directories, args }:
let
  call =
    file:
    let
      test = import file;
    in
    test (builtins.intersectAttrs (builtins.functionArgs test) args);
  inGroup =
    group: directory:
    lib.mapAttrs'
      (
        fileName: _:
        lib.nameValuePair "${group}-${lib.removeSuffix ".nix" fileName}" (call (directory + "/${fileName}"))
      )
      (
        lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".nix" name) (
          builtins.readDir directory
        )
      );
  checks = lib.concatMapAttrs inGroup directories;
  isVm = name: lib.hasSuffix "-vm" name;
in
{
  nonVm = lib.filterAttrs (name: _: !isVm name) checks;
  vm = lib.filterAttrs (name: _: isVm name) checks;
}
