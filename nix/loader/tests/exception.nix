# exception（`nix/loader/exception.nix`）を、偽の file で試す。
# exception が何を書き、その file が何を受け取り、何が、exception の書くものを
# 止めるか（`nix/loader/default.nix` の 4.1・4.3・4.4）。通れば、
# `true` を返す。
#
# `default.nix` と同じく、`kept` は、規則を守る偽の file。規則を破る例は、
# どれも、file を置き換えるか、加えるか、除く。
#
# 本体は、exception を読まない。単位の `config` に `exception` がないことは、
# `layers.nix`（"what a file gets and reads"）が示す。
# 読むと、attribute がないというエラーで止まる。`builtins.tryEval` は、
# それを捕まえないので、ここには、読む例を置かない。
{
  lib,
  flakeWith,
  expect,
  evaluates,
  definitions,
}:
let
  # 偽の input。2026-06-02 に変わった `self` と、file が名前で挙げるもの
  # 1 つ。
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
    # 本体の単位。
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
    # その上の層の単位。
    "layers/features/f/values.nix" = {
      layers.features.f.values.value = "above";
    };
    # 見直しの期限が、flake の変わった日と同じ exception。まだ効く。
    "exception/e/exception.nix" = {
      exception.e = {
        reason = "a fake reason";
        reviewBy = "20260602";
      };
    };
    "exception/e/layers/programs/p/home.nix" = {
      layers.programs.p.home.seen = [ "exception" ];
    };
    # 単位の entry の外に option を宣言する、exception の module。
    "exception/e/layers/programs/p/common.nix" = {
      layers.programs.p.common.options.other = lib.mkOption { default = "exception"; };
    };
    # exception の file が受け取るものと、flake 側から読むもの。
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
    # exception だけにある単位。試みなど。
    "exception/e/layers/programs/t/values.nix" =
      { upstream }:
      {
        layers.programs.t.values = { inherit (upstream) value; };
      };
    # 見直しの期限が、もっと後の、もう 1 つの exception。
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
  # file が `files` のとき、`layers` の `path`（`"programs.p.home"` など）を
  # 読むと止まるか。`path` は `kept` にあるものに限り、綴りを間違えた path を
  # 通さない。
  stops =
    files: path:
    let
      at = lib.splitString "." path;
    in
    lib.hasAttrByPath at passing.layers && !evaluates (lib.getAttrFromPath at (flake files).layers);
  # `kept` の、exception の entry を `entry` にしたもの。
  entered =
    entry:
    kept
    // {
      "exception/e/exception.nix" = {
        exception.e = entry;
      };
    };
  # `kept` の、exception `e` の見直しの期限を、flake の変わった日の前の
  # 日にしたもの。
  expired = flake (entered {
    reason = "a fake reason";
    reviewBy = "20260601";
  });
  # `kept` の、exception の class の file を、構文エラーのあるものにしたもの。
  broken = flake (
    kept
    // {
      "exception/e/layers/programs/p/home.nix" = import (builtins.toFile "unparsed.nix" "{ layers = ");
    }
  );
in
# 4.4：exception の file は、`nix/` の下の同じ path が指す、層の option を
# 書く。class は、file ごとに 1 つの module を持ち、module の場所は、
# その file。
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
# 4.1：`nix/exception/` の `.nix` のうち、exception の entry でもなく、
# 単位にも入らないものは、道具を除くすべての層を止め、library は止めない。
# 単位に入っていても、単位の option をどれも指さない exception の file は、
# その単位を止める。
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
# 4.4：書く option のほかは、exception の file の中身に、
# 本体の規則が掛からない。`lib` と、`config` と、1 つずつ名前で渡される
# input と、`self` を受け取る。上の層も読める。本体が書く値にも、
# 優先度を付けて書ける。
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
# 4.4：構成の中で、exception の module は、単位の entry の外にも option を
# 宣言できる。
assert expect "what a module of an exception declares"
  (lib.evalModules { modules = passing.layers.programs.p.common; }).config.other
  "exception";
# 4.1・4.4：exception の file も、自分の path が指す option だけを書く。
assert stops (
  kept
  // {
    "exception/e/layers/programs/p/values.nix" = {
      layers.programs.t.values = { };
    };
  }
) "programs.p.values";
# 4.3：引数と同じ名前の input は、exception の file でも、
# その引数に隠れてしまう。
assert !evaluates (flakeWith (inputs // { lib = { }; }) kept).layers.programs.t.values;
# 4.4：exception の entry は、`exception.nix` 1 つだけ。`reason` と `reviewBy`
# （YYYYMMDD）を書き、ほかのもの（Host など）は書けない。entry がないか、
# 誤っていれば、exception の書くものが止まる。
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
# 4.4：`reviewBy` を過ぎると、exception の書くものが、誤りと同じように止まる。
# ほかは止まらない。exception が書く単位の、ほかの option も、ほかの単位も、
# library も、ほかの exception も。class の module の数は、止まっていても
# 分かる。期限の日には、まだ効く（`kept`）。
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
# 4.4：exception の誤りは、単位の誤りと同じように、その file が書く option を
# 読む評価だけを止める。class の module の数は、それでも分かる。
assert expect "a class file of an exception that does not parse is counted"
  (lib.length broken.layers.programs.p.home)
  2;
assert evaluates broken.layers.programs.p.values;
assert evaluates broken.layers.programs.t.values;
true
