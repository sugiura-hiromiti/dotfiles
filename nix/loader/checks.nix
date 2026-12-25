# The checks that the mechanism makes of the tests of the library and of the
# units (docs/flake-modules.md 4.1 and 4.5).
#
# A file of `nix/library/tests/` writes `library.tests.<name>`, a value that
# is `true` when the test passes. It becomes the check `library-<name>`. Any
# other value, or a failed assertion in it, stops only that check.
#
# A file of the `tests/` of a unit writes `layers.<layer>.<unit>.tests.<name>`,
# a function that gives the derivation of the test for `pkgs`. It becomes the
# check `<layer>-<unit>-<name>`, a VM test when its name ends in `-vm`. A value
# that is no function, a function that gives no derivation, and two tests
# whose checks have the same name stop only those checks.
#
# It gives the VM tests as `vm`, and the other checks as `nonVm`.
{ lib }:
{
  pkgs,
  library,
  layers,
}:
let
  inherit (import ./file.nix { inherit lib; }) quote;

  ofLibrary = lib.mapAttrs' (
    name: result:
    lib.nameValuePair "library-${name}" (
      pkgs.runCommandLocal "library-${name}" { } (
        if result == true then
          ''touch "$out"''
        else
          throw "`library.tests.${name}` is not `true`, but a test of the library is `true` when it passes (docs/flake-modules.md 4.5)."
      )
    )
  ) (library.tests or { });

  # The tests of the units, each with the name of its check.
  tests = lib.concatLists (
    lib.mapAttrsToList (
      layer: units:
      lib.concatLists (
        lib.mapAttrsToList (
          unit: options:
          lib.mapAttrsToList (name: test: {
            check = "${layer}-${unit}-${name}";
            option = "layers.${layer}.${unit}.tests.${name}";
            inherit test;
          }) options.tests
        ) units
      )
    ) layers
  );
  ofUnits = lib.mapAttrs (
    check: same:
    let
      inherit (lib.head same) option test;
      derivation = test pkgs;
    in
    if lib.length same > 1 then
      throw "${
        quote (map (entry: entry.option) same)
      } all become the check `${check}`, but each test of a unit has a check of its own. Rename one (docs/flake-modules.md 4.5)."
    else if !lib.isFunction test then
      throw "`${option}` is no function, but a test of a unit is a function that gives the derivation of the test for `pkgs` (docs/flake-modules.md 4.5)."
    else if !lib.isDerivation derivation then
      throw "`${option}` gives no derivation for `pkgs`, but a test of a unit is a function that gives the derivation of the test (docs/flake-modules.md 4.5)."
    else
      derivation
  ) (lib.groupBy (entry: entry.check) tests);
  isVm = name: lib.hasSuffix "-vm" name;
in
{
  nonVm = ofLibrary // lib.filterAttrs (name: _: !isVm name) ofUnits;
  vm = lib.filterAttrs (name: _: isVm name) ofUnits;
}
