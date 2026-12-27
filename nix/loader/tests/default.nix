# The mechanism (`nix/loader/`) with fake files: what it reads, what it gives
# a file, and what stops an evaluation (nix/loader/default.nix 3, 4.1 and 4.3).
# The layers are in `layers.nix`, the exceptions in `exception.nix`, the
# writers of the upstream options in `writers.nix`, the configurations of the
# Hosts in `hosts.nix`, and the outputs of the flake in `outputs.nix`.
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
assert import ./outputs.nix {
  inherit
    lib
    pkgs
    flakeWith
    expect
    evaluates
    ;
};
pkgs.runCommandLocal "loader" { } ''touch "$out"''
