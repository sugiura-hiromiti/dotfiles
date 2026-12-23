# The checks that the mechanism makes of the tests of the library
# (docs/flake-modules.md 4.1 and 4.5). A file of `nix/library/tests/` writes
# `library.tests.<name>`, a value that is `true` when the test passes. It
# becomes the check `library-<name>`. Any other value, or a failed assertion
# in it, stops only that check.
{ lib }:
{ pkgs, library }:
lib.mapAttrs' (
  name: result:
  lib.nameValuePair "library-${name}" (
    pkgs.runCommandLocal "library-${name}" { } (
      if result == true then
        ''touch "$out"''
      else
        throw "`library.tests.${name}` is not `true`, but a test of the library is `true` when it passes (docs/flake-modules.md 4.5)."
    )
  )
) (library.tests or { })
