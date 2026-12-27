# The outputs of the flake that the mechanism collects
# (`nix/loader/outputs.nix`) with fake files: those that the tools write, the
# checks of the tests of the library and of the units, and what an error in a
# file stops (nix/loader/default.nix 4.1, 4.3 and 4.5). It gives `true`.
#
# As in `default.nix`, `kept` holds fake files that keep the rules, and each
# case that breaks a rule replaces or adds files. The outputs that hold the
# configurations are in `hosts.nix`.
{
  lib,
  pkgs,
  flakeWith,
  expect,
  evaluates,
}:
let
  build = pkgs: pkgs.runCommandLocal "fake" { } ''touch "$out"'';
  app = pkgs: {
    type = "app";
    program = "${build pkgs}";
  };

  kept = {
    "library/tests/kept.nix" = {
      library.tests.kept = true;
    };
    "layers/base/b/tests/kept.nix" = {
      layers.base.b.tests.kept = build;
    };
    "layers/base/b/tests/kept-vm.nix" = {
      layers.base.b.tests.kept-vm = build;
    };
    # Two tools.
    "layers/tools/t/apps/app.nix" = {
      layers.tools.t.apps.app = app;
    };
    "layers/tools/t/checks/check.nix" = {
      layers.tools.t.checks.check = build;
    };
    "layers/tools/t/devShells/shell.nix" = {
      layers.tools.t.devShells.shell = build;
    };
    "layers/tools/t/formatter.nix" = {
      layers.tools.t.formatter = build;
    };
    "layers/tools/t/outputs/output.nix" = {
      layers.tools.t.outputs.output = "output";
    };
    "layers/tools/t/tests/test.nix" = {
      layers.tools.t.tests.test = build;
    };
    "layers/tools/u/apps/other.nix" = {
      layers.tools.u.apps.other = app;
    };
  };
  # The outputs of `kept` with `files` added or in place of its own.
  outputsWith = files: (flakeWith { } (kept // files)).outputs;
  passing = outputsWith { };
  # The names of `outputs`, those of a platform for `pkgs`.
  names =
    outputs: pkgs:
    lib.mapAttrs (_: lib.attrNames) {
      apps = outputs.apps pkgs;
      checks = outputs.checks pkgs;
      devShells = outputs.devShells pkgs;
      inherit (outputs) flake;
    };
  darwin.stdenv.hostPlatform = {
    isLinux = false;
    system = "aarch64-darwin";
  };

  # `kept` with a file of a tool that does not parse, one that does not
  # evaluate, and one that names no option of its unit.
  unparsed = outputsWith {
    "layers/tools/t/apps/app.nix" = import (builtins.toFile "unparsed.nix" "{ layers = ");
  };
  thrown = outputsWith { "layers/tools/t/apps/app.nix" = throw "a file that does not evaluate"; };
  strayed = outputsWith { "layers/tools/t/stray.nix" = { }; };
  # `kept` with a file outside every unit.
  outside = outputsWith { "layers/programs/stray.nix" = { }; };
  # `kept` with a second tool that writes the app `app`.
  clashing = outputsWith {
    "layers/tools/u/apps/app.nix" = {
      layers.tools.u.apps.app = app;
    };
  };

  # The checks of `kept` with tests that fail: one of the library that gives
  # something other than `true`, one whose assertion fails, one of a unit that
  # is no function, one whose function gives no derivation, and one in each of
  # two units whose names make the same name of a check.
  failing =
    (outputsWith {
      "library/tests/wrong.nix" = {
        library.tests.wrong = false;
      };
      "library/tests/failed.nix" = {
        library.tests.failed =
          assert false;
          true;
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
    }).checks
      pkgs;
in
# 4.1: the outputs hold what each tool writes, and the checks also hold the
# tests of the library and of the units, on Linux only (4.5), and the tests of
# the mechanism.
assert expect "the outputs on Linux" (names passing pkgs) {
  apps = [
    "app"
    "other"
  ];
  checks = [
    "base-b-kept"
    "base-b-kept-vm"
    "check"
    "library-kept"
    "loader"
    "non-vm"
    "tools-t-test"
  ];
  devShells = [ "shell" ];
  flake = [
    "darwinConfigurations"
    "homeConfigurations"
    "nixosConfigurations"
    "output"
  ];
};
assert expect "the checks on Darwin" (names passing darwin).checks [
  "check"
  "non-vm"
];
assert expect "the checks that need no VM" (lib.attrNames (passing.checks pkgs).non-vm.entries) [
  "base-b-kept"
  "check"
  "library-kept"
  "loader"
  "tools-t-test"
];
assert evaluates (passing.apps pkgs).app;
assert evaluates (passing.devShells pkgs).shell.drvPath;
assert evaluates (passing.formatter pkgs).drvPath;
# `loader` is this test, and `non-vm` holds it.
assert evaluates (
  lib.mapAttrs (_: check: check.drvPath) (
    removeAttrs (passing.checks pkgs) [
      "loader"
      "non-vm"
    ]
  )
);
assert expect "an output of no platform" passing.flake.output "output";
# 4.3: an error in a file of a tool stops only the outputs that read it. The
# names of the outputs are known without reading the files, so that another
# output, such as the devShell or the formatter, still evaluates.
assert expect "the outputs with a file that does not parse" (names unparsed pkgs) (
  names passing pkgs
);
assert evaluates (unparsed.apps pkgs).other;
assert evaluates (unparsed.devShells pkgs).shell.drvPath;
assert !evaluates (thrown.apps pkgs).app;
assert evaluates (thrown.apps pkgs).other;
assert expect "the outputs with a file that names no option" (names strayed pkgs) (
  names passing pkgs
);
assert !evaluates (strayed.apps pkgs).app;
assert evaluates (strayed.apps pkgs).other;
# 4.3: nor does a file outside every unit stop the tools.
assert evaluates (outside.devShells pkgs).shell.drvPath;
assert evaluates (outside.formatter pkgs).drvPath;
# 4.1: two tools that write the same output stop only it.
assert !evaluates (clashing.apps pkgs).app;
assert evaluates (clashing.apps pkgs).other;
# 4.5: a test that fails stops only its own check, and so do tests whose
# checks have the same name.
assert expect "the failing tests that build"
  (lib.filter (name: evaluates failing.${name}.drvPath) [
    "base-b-kept"
    "library-failed"
    "library-kept"
    "library-wrong"
    "programs-a-b-c"
    "programs-p-given"
    "programs-p-wrong"
  ])
  [
    "base-b-kept"
    "library-kept"
  ];
true
