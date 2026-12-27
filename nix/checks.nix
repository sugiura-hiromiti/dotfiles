{ lib, pkgs }:
let
  # The hand-written tests, which run on Linux only. A test that only
  # evaluates gives the same result on every platform, and fakes the platform
  # where it tests Darwin; the other tests run Linux programs and VMs.
  tests = import ./lib/test-tree.nix { inherit lib; } {
    root = ../.;
    groups = {
      # A meta test builds what it needs from fixtures, not from the real
      # units.
      meta = {
        directory = ./tests/meta;
        forbidden = [ ./layers ];
      };
    };
    args = { inherit lib pkgs; };
  };
in
lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux (tests.nonVm // tests.vm)
