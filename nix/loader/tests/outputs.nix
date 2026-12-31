# 仕組みが集める flake の出力（`nix/loader/outputs.nix`）を、偽の file で試す。
# 構成を入れる出力は、`hosts.nix` で試す。通れば、`true` を返す。`kept` は、
# `default.nix` と同じ。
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
    # 2 つの道具。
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
  # `kept` に `files` を加えるか置き換えたものの、出力。
  outputsWith = files: (flakeWith { } (kept // files)).outputs;
  passing = outputsWith { };
  # `outputs` の名前。platform ごとの出力は、`pkgs` のもの。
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

  # `kept` の道具の file に、誤りを入れたもの。順に、構文エラーのある file、
  # 評価できない file、単位の option をどれも指さない file。
  unparsed = outputsWith {
    "layers/tools/t/apps/app.nix" = import (builtins.toFile "unparsed.nix" "{ layers = ");
  };
  thrown = outputsWith { "layers/tools/t/apps/app.nix" = throw "評価できない file"; };
  strayed = outputsWith { "layers/tools/t/stray.nix" = { }; };
  # `kept` に、どの単位にも入らない file を加えたもの。
  outside = outputsWith { "layers/programs/stray.nix" = { }; };
  # `kept` の 2 つ目の道具も、app `app` を書くようにしたもの。
  clashing = outputsWith {
    "layers/tools/u/apps/app.nix" = {
      layers.tools.u.apps.app = app;
    };
  };

  # `kept` に、失敗するテストを加えたものの checks。`a-b` の `c` と `a` の
  # `b-c` は、check の名前が同じになる。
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
# 4.1・4.5：テストの check があるのは、Linux だけ。
assert expect "Linux の出力" (names passing pkgs) {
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
    "loader-files"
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
assert expect "Darwin の check" (names passing darwin).checks [
  "check"
  "non-vm"
];
assert expect "VM の要らない check" (lib.attrNames (passing.checks pkgs).non-vm.entries) [
  "base-b-kept"
  "check"
  "library-kept"
  "loader"
  "loader-files"
  "tools-t-test"
];
assert evaluates (passing.apps pkgs).app;
assert evaluates (passing.devShells pkgs).shell.drvPath;
assert evaluates (passing.formatter pkgs).drvPath;
# `loader` は、このテスト自身。`non-vm` は、それを持つ。
assert evaluates (
  lib.mapAttrs (_: check: check.drvPath) (
    removeAttrs (passing.checks pkgs) [
      "loader"
      "non-vm"
    ]
  )
);
assert expect "platform ごとに分けない出力" passing.flake.output "output";
# 4.3：道具の file の誤りは、それを読む出力だけを止める。
assert expect "構文エラーのある file があるときの出力" (names unparsed pkgs) (names passing pkgs);
assert evaluates (unparsed.apps pkgs).other;
assert evaluates (unparsed.devShells pkgs).shell.drvPath;
assert !evaluates (thrown.apps pkgs).app;
assert evaluates (thrown.apps pkgs).other;
assert expect "option を指さない file があるときの出力" (names strayed pkgs) (names passing pkgs);
assert !evaluates (strayed.apps pkgs).app;
assert evaluates (strayed.apps pkgs).other;
# 4.1：単位の option をどれも指さない file は、check `loader-files` も止める。
assert !evaluates (strayed.checks pkgs).loader-files.drvPath;
# 4.3：どの単位にも入らない file も、道具を止めない。
assert evaluates (outside.devShells pkgs).shell.drvPath;
assert evaluates (outside.formatter pkgs).drvPath;
# 4.1：2 つの道具が同じ出力を書くと、その出力だけが止まる。
assert !evaluates (clashing.apps pkgs).app;
assert evaluates (clashing.apps pkgs).other;
# 4.5：失敗するテストと、check の名前が同じになるテストは、その check だけを
# 止める。
assert expect "失敗するテストがあっても評価できる check"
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
