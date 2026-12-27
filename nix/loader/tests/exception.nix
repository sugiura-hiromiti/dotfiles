# The exceptions (`nix/loader/exception.nix`) with fake files: what an
# exception writes, what its files get, and what stops what it writes
# (nix/loader/default.nix 4.1, 4.3 and 4.4). It gives `true`.
#
# As in `default.nix`, `kept` holds fake files that keep the rules, and each
# case that breaks a rule replaces, adds or removes files.
#
# The body does not read the exceptions: a unit gets no `exception` in its
# `config`, as `layers.nix` shows ("what a file gets and reads"). Reading one
# stops with a missing attribute, which `builtins.tryEval` does not catch, so
# no case here reads it.
{
  lib,
  flakeWith,
  expect,
  evaluates,
  definitions,
}:
let
  # Fake inputs: `self`, which changed on 2026-06-02, and one that a file
  # names.
  inputs = {
    self = {
      lastModifiedDate = "20260602093000";
      outputs = { };
    };
    upstream.value = "upstream";
  };
  flake = flakeWith inputs;

  kept = {
    "library/shared.nix" = {
      library.shared.value = "library";
    };
    # A unit of the body.
    "layers/programs/p/home.nix" = {
      layers.programs.p.home.seen = [ "body" ];
    };
    "layers/programs/p/nixos.nix" = {
      layers.programs.p.nixos.seen = [ "body" ];
    };
    "layers/programs/p/values.nix" = {
      layers.programs.p.values = {
        body = "body";
        overridden = "body";
      };
    };
    # A unit in the layer above it.
    "layers/features/f/values.nix" = {
      layers.features.f.values.value = "above";
    };
    # An exception, to be reviewed on the day that the flake changed: it still
    # holds.
    "exception/e/exception.nix" = {
      exception.e = {
        reason = "a fake reason";
        reviewBy = "20260602";
      };
    };
    "exception/e/layers/programs/p/home.nix" = {
      layers.programs.p.home.seen = [ "exception" ];
    };
    # A module of an exception that declares an option outside the entry of
    # its unit.
    "exception/e/layers/programs/p/common.nix" = {
      layers.programs.p.common.options.other = lib.mkOption { default = "exception"; };
    };
    # What a file of an exception gets, and what it reads of the flake side.
    "exception/e/layers/programs/p/values.nix" =
      {
        lib,
        config,
        self,
        upstream,
      }:
      {
        layers.programs.p.values = {
          overridden = lib.mkForce "exception";
          above = config.layers.features.f.values.value;
          changed = self.lastModifiedDate;
          inherit (upstream) value;
        };
      };
    # A unit that only an exception has, such as a trial.
    "exception/e/layers/programs/t/values.nix" =
      { upstream }:
      {
        layers.programs.t.values = { inherit (upstream) value; };
      };
    # Another exception, to be reviewed later.
    "exception/g/exception.nix" = {
      exception.g = {
        reason = "another fake reason";
        reviewBy = "20270101";
      };
    };
    "exception/g/layers/programs/p/darwin.nix" = {
      layers.programs.p.darwin.seen = [ "another exception" ];
    };
  };
  passing = flake kept;
  # Whether the files `files` stop reading `layers` at `path`, such as
  # `"programs.p.home"`. The path is one that `kept` has, so that a misspelt
  # one does not pass.
  stops =
    files: path:
    let
      at = lib.splitString "." path;
    in
    lib.hasAttrByPath at passing.layers && !evaluates (lib.getAttrFromPath at (flake files).layers);
  # `kept` with `entry` as the entry of the exception.
  entered =
    entry:
    kept
    // {
      "exception/e/exception.nix" = {
        exception.e = entry;
      };
    };
  # `kept` with the exception `e` to be reviewed the day before the flake
  # changed.
  expired = flake (entered {
    reason = "a fake reason";
    reviewBy = "20260601";
  });
  # `kept` with a class file of the exception that does not parse.
  broken = flake (
    kept
    // {
      "exception/e/layers/programs/p/home.nix" = import (builtins.toFile "unparsed.nix" "{ layers = ");
    }
  );
in
# 4.4: a file of an exception writes the option of the layers that the same
# path below `nix/` names. A class holds one module for each file, located at
# it.
assert expect "a class with a file of an exception" (definitions passing.layers.programs.p.home) [
  {
    file = "nix/exception/e/layers/programs/p/home.nix";
    value = [ "exception" ];
  }
  {
    file = "nix/layers/programs/p/home.nix";
    value = [ "body" ];
  }
];
# 4.1: a `.nix` file of `nix/exception/` that is neither the entry of an
# exception nor in a unit stops every layer but the tools, and not the library.
# A file of an exception in a unit that names none of its options stops the
# unit.
assert expect "the files of exceptions in no unit that stop something else" (lib.filter
  (
    path:
    let
      strayed = flake (kept // { ${path} = { }; });
    in
    lib.any (layer: evaluates strayed.layers.${layer} != (layer == "tools")) (
      lib.attrNames strayed.layers
    )
    || !evaluates strayed.library.shared
  )
  [
    "exception/stray.nix"
    "exception/e/notes.nix"
    "exception/e/exception/reason.nix"
    "exception/e/library/shared.nix"
    "exception/e/layers/stray.nix"
    "exception/e/layers/programs/stray.nix"
  ]
) [ ];
assert stops (kept // { "exception/e/layers/programs/p/hom.nix" = { }; }) "programs.p.nixos";
# 4.4: but for the option that it writes, the rules of the body do not reach
# what a file of an exception holds. It gets `lib`, `config`, each input by
# its name, and `self`; it reads the layers above; it writes, with a
# priority, a value that the body writes.
assert expect "what a file of an exception gets and reads" passing.layers.programs.p.values {
  body = "body";
  overridden = "exception";
  above = "above";
  changed = "20260602093000";
  value = "upstream";
};
assert expect "a unit that only an exception has" passing.layers.programs.t.values {
  value = "upstream";
};
# 4.4: in a configuration, a module of an exception declares options outside
# the entry of its unit.
assert expect "what a module of an exception declares"
  (lib.evalModules { modules = passing.layers.programs.p.common; }).config.other
  "exception";
# 4.4 and 4.1: a file of an exception writes only the option that its path
# names.
assert stops (
  kept
  // {
    "exception/e/layers/programs/p/values.nix" = {
      layers.programs.t.values = { };
    };
  }
) "programs.p.values";
# 4.3: an input with the name of an argument would hide it in a file of an
# exception too.
assert !evaluates (flakeWith (inputs // { lib = { }; }) kept).layers.programs.t.values;
# 4.4: an exception has one entry, `exception.nix`, which writes its `reason`
# and `reviewBy`, YYYYMMDD, and nothing else, such as a Host. Without it, or
# with a wrong one, what the exception writes stops.
assert stops (removeAttrs kept [ "exception/e/exception.nix" ]) "programs.p.home";
assert stops (entered { reviewBy = "20260602"; }) "programs.p.home";
assert stops (entered {
  reason = " ";
  reviewBy = "20260602";
}) "programs.p.home";
assert stops (entered { reason = "a fake reason"; }) "programs.p.home";
assert stops (entered {
  reason = "a fake reason";
  reviewBy = "2027-01-01";
}) "programs.p.home";
assert stops (entered {
  reason = "a fake reason";
  reviewBy = "20260602";
  hosts = [ "h" ];
}) "programs.p.home";
assert stops (
  kept
  // {
    "exception/e/exception.nix" = {
      exception.other = {
        reason = "a fake reason";
        reviewBy = "20260602";
      };
    };
  }
) "programs.p.home";
# 4.4: after its `reviewBy`, what an exception writes stops, as an error does,
# and nothing else: not the other options of a unit that it writes, nor other
# units, the library or other exceptions. A class is still counted. On the day
# itself, it holds (`kept`).
assert !evaluates expired.layers.programs.p.home;
assert !evaluates expired.layers.programs.p.values;
assert !evaluates expired.layers.programs.t.values;
assert expect "a class with a file of an expired exception is counted"
  (lib.length expired.layers.programs.p.home)
  2;
assert evaluates expired.layers.programs.p.nixos;
assert evaluates expired.layers.programs.p.darwin;
assert evaluates expired.layers.features.f.values;
assert evaluates expired.library.shared;
# 4.4: an error in an exception, as in a unit, stops only what reads the
# option that its file writes. A class is still counted.
assert expect "a class file of an exception that does not parse is counted"
  (lib.length broken.layers.programs.p.home)
  2;
assert evaluates broken.layers.programs.p.values;
assert evaluates broken.layers.programs.t.values;
true
