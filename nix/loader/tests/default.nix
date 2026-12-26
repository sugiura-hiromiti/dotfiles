# The mechanism (`nix/loader/`) with fake files: what it reads, what it gives
# a file, what stops an evaluation, and the checks that it makes of the tests
# of the library and of the units (docs/flake-modules.md 3, 4.1, 4.3 and 4.5).
# The layers are in `layers.nix`, the exceptions in `exception.nix`, the
# writers of the upstream options in `writers.nix`, and the configurations of
# the Hosts in `hosts.nix`.
#
# `kept` holds fake files that keep the rules, and evaluates. Each case that
# breaks a rule replaces or adds files, so that the rule is the only thing
# that changes. A rule stops with `throw`, which `builtins.tryEval` catches
# without its message. The copy of an entry needs files on disk, in
# `fixture/`.
{ lib, pkgs }:
let
  load = import ../load.nix { inherit lib; };

  # The fake files `files`, by their paths below `nix/`, as `load` takes them.
  entriesOf = lib.mapAttrs (
    path: value: {
      file = "nix/${path}";
      inherit value;
    }
  );
  # The flake side of the fake files `files` and of the fake inputs of the
  # flake `inputs`.
  flakeWith =
    inputs: files:
    (lib.evalModules {
      modules = [
        (load {
          inherit inputs;
          entries = entriesOf files;
          reports = [ ];
        })
      ];
    }).config;
  flake = flakeWith { };

  kept = {
    "library/names.nix" =
      { config, ... }:
      {
        library.names.seen = lib.attrNames config;
      };
    "library/split/first.nix" = {
      library.split.first = 1;
    };
    "library/split/second.nix" =
      { lib, ... }:
      {
        library.split.second = lib.max 1 2;
      };
  };

  expect =
    name: actual: expected:
    lib.assertMsg (
      actual == expected
    ) "loader: ${name}: got ${builtins.toJSON actual}, not ${builtins.toJSON expected}";
  evaluates = value: (builtins.tryEval (builtins.deepSeq value true)).success;
  # The definitions that `modules`, those of a class, make of the option
  # `seen`, each with its file, in the order of the files. The order in which a
  # configuration merges them is the module system's. As a configuration, it
  # declares `assertions`, which the mechanism writes in each module of a unit.
  definitions =
    modules:
    lib.sort (a: b: a.file < b.file) (
      map (definition: { inherit (definition) file value; })
        (lib.evalModules {
          modules = modules ++ [
            {
              options.seen = lib.mkOption { type = lib.types.listOf lib.types.str; };
              options.assertions = lib.mkOption { type = lib.types.listOf lib.types.raw; };
            }
          ];
        }).options.seen.definitionsWithLocations
    );
  # Whether `kept`, with `files` added or in place of its own, stops
  # `library.<name>`.
  stops = files: name: !evaluates (flake (kept // files)).library.${name};

  passing = flake kept;
  # `kept` with a file that does not parse and one that does not evaluate.
  broken = flake (
    kept
    // {
      "library/unparsed.nix" = import (builtins.toFile "unparsed.nix" "{ library = ");
      "library/thrown.nix" = throw "a file that does not evaluate";
    }
  );
  copied =
    (lib.evalModules {
      modules = [ (import ../. { inherit lib; } { root = ./fixture; }) ];
    }).config;
  # The checks that the mechanism makes of `kept` with `files` added.
  checksWith =
    files:
    import ../checks.nix { inherit lib; } {
      inherit pkgs;
      inherit (flake (kept // files)) library layers;
    };
  # The checks of `kept` with three tests of the library: one that passes, one
  # that gives something other than `true`, and one whose assertion fails.
  tested = checksWith {
    "library/tests/kept.nix" = {
      library.tests.kept = true;
    };
    "library/tests/wrong.nix" = {
      library.tests.wrong = false;
    };
    "library/tests/failed.nix" = {
      library.tests.failed =
        assert false;
        true;
    };
  };
  # The checks of `kept` with tests of units: one that builds, a VM test, one
  # that is no function, one whose function gives no derivation, and one in
  # each of two units whose names make the same name of a check.
  build = pkgs: pkgs.runCommandLocal "test" { } ''touch "$out"'';
  unitTested = checksWith {
    "layers/base/b/tests/kept.nix" = {
      layers.base.b.tests.kept = build;
    };
    "layers/base/b/tests/machine.nix" = {
      layers.base.b.tests.machine-vm = build;
    };
    "layers/programs/p/tests/wrong.nix" = {
      layers.programs.p.tests.wrong = true;
    };
    "layers/programs/p/tests/given.nix" = {
      layers.programs.p.tests.given = _: { };
    };
    "layers/programs/a-b/tests/c.nix" = {
      layers.programs.a-b.tests.c = build;
    };
    "layers/programs/a/tests/b-c.nix" = {
      layers.programs.a.tests.b-c = build;
    };
  };
in
assert expect "a file of the library sees only the library" passing.library.names.seen [
  "library"
];
assert expect "the files of a directory write one entry" passing.library.split {
  first = 1;
  second = 2;
};
# 4.1: a file writes the option that its path names, and nothing else.
assert stops {
  "library/names.nix" = {
    library.other.seen = [ ];
  };
} "names";
assert stops {
  "library/names.nix" = {
    library.names.seen = [ ];
    other = { };
  };
} "names";
# 4.3: a file gets only the arguments that it names, out of `lib` and
# `config`, even with a default.
assert stops {
  "library/names.nix" = { self, ... }: { library.names.seen = self; };
} "names";
assert stops {
  "library/names.nix" =
    {
      pkgs ? null,
    }:
    {
      library.names.seen = pkgs;
    };
} "names";
# 4.3: a file that does not evaluate stops only what uses it.
assert evaluates broken.library.names;
assert evaluates broken.library.split;
assert !evaluates broken.library.thrown;
# 4.3: an entry of the library, a unit and an exception are each read from a
# copy of their own, so that a path in them reaches nothing outside.
assert expect "the directory of a file entry" copied.library.file.here builtins.storeDir;
assert expect "the parent of a directory entry" copied.library.directory.parent builtins.storeDir;
assert expect "the parent of a unit" copied.layers.programs.p.values.parent builtins.storeDir;
assert expect "the parent of an exception" copied.exception.e.reason builtins.storeDir;
# 4.5: each test of the library is a check, which builds only when the test
# gives `true`. A test that fails stops only its own check.
assert expect "the tests of the library are checks" (lib.attrNames tested.nonVm) [
  "library-failed"
  "library-kept"
  "library-wrong"
];
assert evaluates tested.nonVm.library-kept.drvPath;
assert !evaluates tested.nonVm.library-wrong.drvPath;
assert !evaluates tested.nonVm.library-failed.drvPath;
# 4.5: each test of a unit is the check `<layer>-<unit>-<name>`, a VM test
# when its name ends in `-vm`. A test that is no function or gives no
# derivation stops only its own check, and so do tests whose checks have the
# same name.
assert expect "the tests of the units are checks" (lib.attrNames unitTested.nonVm) [
  "base-b-kept"
  "programs-a-b-c"
  "programs-p-given"
  "programs-p-wrong"
];
assert expect "a test of a unit whose name ends in -vm is a VM test" (lib.attrNames unitTested.vm) [
  "base-b-machine-vm"
];
assert evaluates unitTested.nonVm.base-b-kept.drvPath;
assert evaluates unitTested.vm.base-b-machine-vm.drvPath;
assert !evaluates unitTested.nonVm.programs-p-wrong.drvPath;
assert !evaluates unitTested.nonVm.programs-p-given.drvPath;
assert !evaluates unitTested.nonVm.programs-a-b-c.drvPath;
assert expect "a flake without tests has no checks" (checksWith { }) {
  nonVm = { };
  vm = { };
};
assert import ./layers.nix {
  inherit
    lib
    flakeWith
    expect
    evaluates
    definitions
    ;
};
assert import ./exception.nix {
  inherit
    lib
    flakeWith
    expect
    evaluates
    definitions
    ;
};
assert import ./writers.nix { inherit lib flakeWith expect; };
assert import ./hosts.nix {
  inherit
    lib
    load
    entriesOf
    expect
    evaluates
    ;
};
pkgs.runCommandLocal "loader" { } ''touch "$out"''
