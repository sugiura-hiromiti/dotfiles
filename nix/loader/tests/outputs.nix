# 仕組みが集める flake の出力（`nix/loader/outputs.nix`）を、
# 偽の file で試す。道具が書く出力と、library と単位のテストの check と、
# file の誤りが止めるもの（`nix/loader/default.nix` の 4.1・4.3・4.5）。
# 通れば、`true` を返す。
#
# `default.nix` と同じく、`kept` は、規則を守る偽の file。規則を破る例は、
# どれも、file を置き換えるか加える。構成を入れる出力は、`hosts.nix` で試す。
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
  thrown = outputsWith { "layers/tools/t/apps/app.nix" = throw "a file that does not evaluate"; };
  strayed = outputsWith { "layers/tools/t/stray.nix" = { }; };
  # `kept` に、どの単位にも入らない file を加えたもの。
  outside = outputsWith { "layers/programs/stray.nix" = { }; };
  # `kept` の 2 つ目の道具も、app `app` を書くようにしたもの。
  clashing = outputsWith {
    "layers/tools/u/apps/app.nix" = {
      layers.tools.u.apps.app = app;
    };
  };

  # `kept` に、失敗するテストを加えたものの checks。library のテストは、
  # `true` でないものを返すものと、assertion が失敗するもの。単位のテストは、
  # 関数でないものと、関数が derivation を返さないもの。それに、単位とテストの
  # 名前をつなぐと、同じ check の名前になる、2 つの単位のテスト。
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
# 4.1：出力は、それぞれの道具が書くものを持つ。checks は、library と単位の
# テスト（4.5）と、仕組みのテストも持つ。テストがあるのは、Linux だけ。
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
assert expect "the checks on Darwin" (names passing darwin).checks [
  "check"
  "non-vm"
];
assert expect "the checks that need no VM" (lib.attrNames (passing.checks pkgs).non-vm.entries) [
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
assert expect "an output of no platform" passing.flake.output "output";
# 4.3：道具の file の誤りは、それを読む出力だけを止める。出力の名前は、
# file を読まなくても分かるので、ほかの出力（devShell や formatter など）は、
# 評価できる。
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
# 4.1：単位の option をどれも指さない file は、check `loader-files` も止める。
# 道具の file は、その道具の出力をだれも使わなければ、ほかの所では
# 気付かれない。
assert !evaluates (strayed.checks pkgs).loader-files.drvPath;
# 4.3：どの単位にも入らない file も、道具を止めない。
assert evaluates (outside.devShells pkgs).shell.drvPath;
assert evaluates (outside.formatter pkgs).drvPath;
# 4.1：2 つの道具が同じ出力を書くと、その出力だけが止まる。
assert !evaluates (clashing.apps pkgs).app;
assert evaluates (clashing.apps pkgs).other;
# 4.5：失敗するテストは、自分の check だけを止める。check の名前が同じになる
# テストも、その check だけを止める。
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
