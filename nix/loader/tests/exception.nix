# exception（`nix/loader/exception.nix`）を、偽の file で試す。通れば、`true` を
# 返す。`kept` は、`default.nix` と同じ。
#
# 本体が exception を読めないことは、`layers.nix` の "file が受け取り、読むもの"
# が示す。読むときのエラーは、`builtins.tryEval` が捕まえない。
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
        reason = "偽の理由";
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
        reason = "別の、偽の理由";
        reviewBy = "20270101";
      };
    };
    "exception/g/layers/programs/p/darwin.nix" = {
      layers.programs.p.darwin.seen = [ "another exception" ];
    };
  };
  passing = flake kept;
  # file が `files` のとき、`layers` の `path`（`"programs.p.home"` など）を
  # 読むと止まるか。綴りを間違えた `path` は通さない。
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
    reason = "偽の理由";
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
# 4.4：exception の file は、`nix/` の下の同じ path が指す、層の option を書く。
assert expect "exception の file がある class" (definitions passing.layers.programs.p.home) [
  {
    file = "nix/exception/e/layers/programs/p/home.nix";
    value = [ "exception" ];
  }
  {
    file = "nix/layers/programs/p/home.nix";
    value = [ "body" ];
  }
];
# 4.1：exception の entry でもなく、単位にも入らない `.nix` は、道具を
# 除くすべての層を止める。単位の option をどれも指さない `.nix` は、その単位を
# 止める。
assert expect "どの単位にも入らない exception の file のうち、違うものを止めるもの" (lib.filter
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
# 4.4：exception の file の中身には、本体の規則が掛からない。`self` を受け取り、
# 上の層を読み、本体が書く値を置き換えられる。
assert expect "exception の file が受け取り、読むもの" passing.layers.programs.p.values {
  body = "body";
  overridden = "exception";
  above = "above";
  changed = "20260602093000";
  value = "upstream";
};
assert expect "exception だけにある単位" passing.layers.programs.t.values {
  value = "upstream";
};
# 4.4：exception の module は、単位の entry の外にも option を宣言できる。
assert expect "exception の module が宣言するもの"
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
# 4.3：引数と同じ名前の input は、exception の file でも止める。
assert !evaluates (flakeWith (inputs // { lib = { }; }) kept).layers.programs.t.values;
# 4.4：entry（`exception.nix`）がないか、誤っていれば、exception の書くものが
# 止まる。
assert stops (removeAttrs kept [ "exception/e/exception.nix" ]) "programs.p.home";
assert stops (entered { reviewBy = "20260602"; }) "programs.p.home";
assert stops (entered {
  reason = " ";
  reviewBy = "20260602";
}) "programs.p.home";
assert stops (entered { reason = "偽の理由"; }) "programs.p.home";
assert stops (entered {
  reason = "偽の理由";
  reviewBy = "2027-01-01";
}) "programs.p.home";
assert stops (entered {
  reason = "偽の理由";
  reviewBy = "20260602";
  hosts = [ "h" ];
}) "programs.p.home";
assert stops (
  kept
  // {
    "exception/e/exception.nix" = {
      exception.other = {
        reason = "偽の理由";
        reviewBy = "20260602";
      };
    };
  }
) "programs.p.home";
# 4.4：`reviewBy` を過ぎると、exception の書くものだけが止まる。期限の日には、
# まだ効く（`kept`）。
assert !evaluates expired.layers.programs.p.home;
assert !evaluates expired.layers.programs.p.values;
assert !evaluates expired.layers.programs.t.values;
assert expect "期限の過ぎた exception の file がある class の、module の数"
  (lib.length expired.layers.programs.p.home)
  2;
assert evaluates expired.layers.programs.p.nixos;
assert evaluates expired.layers.programs.p.darwin;
assert evaluates expired.layers.features.f.values;
assert evaluates expired.library.shared;
# 4.4：exception の誤りは、その file が書く option を読む評価だけを止める。
assert expect "構文エラーのある exception の file がある class の、module の数"
  (lib.length broken.layers.programs.p.home)
  2;
assert evaluates broken.layers.programs.p.values;
assert evaluates broken.layers.programs.t.values;
true
