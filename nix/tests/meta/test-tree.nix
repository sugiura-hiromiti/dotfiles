{ lib, pkgs }:
let
  tree = import ../../lib/test-tree.nix { inherit lib; };
  fixtures = ../fixtures/test-tree;
  tests = tree {
    root = fixtures;
    groups.checks.directory = fixtures + "/checks";
    args = {
      marker = "a marker";
      unnamed = throw "a check gets only the arguments that it names";
    };
  };
  crossing = tree {
    root = fixtures;
    groups.crossing = {
      directory = fixtures + "/crossing";
      forbidden = [ (fixtures + "/forbidden") ];
    };
    args = { };
  };
  fails = value: !(builtins.tryEval (builtins.deepSeq value true)).success;
in
# Only the `.nix` files directly in the directory are checks.
assert builtins.attrNames tests.nonVm == [ "checks-plain" ];
assert builtins.attrNames tests.vm == [ "checks-machine-vm" ];
assert tests.nonVm.checks-plain == "a marker";
assert tests.vm.checks-machine-vm == "vm with a marker";
# A file that names a forbidden directory stops every check of its group.
assert fails crossing.nonVm.crossing-names-forbidden;
assert fails crossing.nonVm.crossing-names-allowed;
assert
  (tree {
    root = fixtures;
    groups.crossing.directory = fixtures + "/crossing";
    args = { };
  }).nonVm.crossing-names-allowed == { };
pkgs.runCommandLocal "meta-test-tree" { } ''touch "$out"''
