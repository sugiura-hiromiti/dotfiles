# 仕組み（`nix/loader/`）を、偽の file で試す。ここで試すのは、library の
# file と、entry のコピー（`nix/loader/default.nix` の 4.1・4.3）。コピーを
# 試すには、disk の上の file が要るので、`fixture/` を使う。ほかは、横の
# file で試す。
#
# `kept` は、規則を守る偽の file で、評価が通る。規則を破る例は、どれも、
# file を置き換えるか加えるかして、その規則だけを変える。規則は `throw` で
# 止める。`builtins.tryEval` は、それを捕まえるが、メッセージは渡さない。
{ lib, pkgs }:
let
  load = import ../load.nix { inherit lib; };

  # 偽の file `files` を、`load` が受け取る形にしたもの。名前は、
  # `nix/` より下の path。
  entriesOf = lib.mapAttrs (
    path: value: {
      file = "nix/${path}";
      inherit value;
    }
  );
  # 偽の file `files` と、flake の偽の input `inputs` から作った、flake 側。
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
    ) "loader: ${name}: ${builtins.toJSON actual} になった。正しくは ${builtins.toJSON expected}。";
  evaluates = value: (builtins.tryEval (builtins.deepSeq value true)).success;
  # `config` で失敗する assertion のメッセージの、最初の文。どの file が、
  # どこに書いたか。
  failed =
    config:
    lib.naturalSort (
      map (assertion: lib.head (lib.splitString "。" assertion.message)) (
        lib.filter (assertion: !assertion.assertion) config.assertions
      )
    );
  # 構成で、仕組みが Feature と Program の entry に宣言する `active`
  # （`interface.nix`）の代わり。偽の単位は、どれも効いている。
  active.options.dotfiles =
    lib.genAttrs
      [
        "features"
        "programs"
      ]
      (
        _:
        lib.genAttrs [ "f" "p" "q" ] (_: {
          active = lib.mkOption { default = true; };
        })
      );
  # 上流の、入れ子の構成（`specialisation`）を宣言する module の代わり。
  nesting =
    { extendModules, ... }:
    {
      options.specialisation = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options.configuration = lib.mkOption {
              inherit (extendModules { modules = [ { specialisation = lib.mkOverride 0 { }; } ]; }) type;
            };
          }
        );
        default = { };
      };
    };
  # `modules`（class の module）が option `seen` に書く定義。
  # それぞれに file を付け、file の順に並べる。構成がどの順で merge するかは、
  # module system が決める。構成と同じように、`assertions` を宣言する。
  # 仕組みが、単位のどの module にも、それを書くから。
  definitions =
    modules:
    lib.sort (a: b: a.file < b.file) (
      map (definition: { inherit (definition) file value; })
        (lib.evalModules {
          modules = modules ++ [
            active
            {
              options.seen = lib.mkOption { type = lib.types.listOf lib.types.str; };
              options.assertions = lib.mkOption { type = lib.types.listOf lib.types.raw; };
            }
          ];
        }).options.seen.definitionsWithLocations
    );
  # `kept` に `files` を加えるか置き換えると、`library.<name>` が止まるか。
  stops = files: name: !evaluates (flake (kept // files)).library.${name};

  passing = flake kept;
  # `kept` に、構文エラーのある file と、評価できない file を加えたもの。
  broken = flake (
    kept
    // {
      "library/unparsed.nix" = import (builtins.toFile "unparsed.nix" "{ library = ");
      "library/thrown.nix" = throw "評価できない file";
    }
  );
  copied =
    (lib.evalModules {
      modules = [ (import ../. { inherit lib; } { root = ./fixture; }) ];
    }).config;
in
assert expect "library の file から見える `config`" passing.library.names.seen [
  "library"
];
assert expect "directory の file が書く、1 つの entry" passing.library.split {
  first = 1;
  second = 2;
};
# 4.1：file が書けるのは、自分の path が指す option だけ。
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
# 4.3：file が受け取るのは、`lib` と `config` のうち、名前で挙げた引数だけ。
# ほかの引数は、既定値があっても止まる。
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
# 4.3：評価できない file は、それを使う評価だけを止める。
assert evaluates broken.library.names;
assert evaluates broken.library.split;
assert !evaluates broken.library.thrown;
# 4.3：library の entry と、単位と、exception は、1 つずつ別のコピーから読む。
# だから、file に書いた path は、その外に届かない。
assert expect "file の entry がいる directory" copied.library.file.here builtins.storeDir;
assert expect "directory の entry の上" copied.library.directory.parent builtins.storeDir;
assert expect "単位の directory の上" copied.layers.programs.p.values.parent builtins.storeDir;
assert expect "exception の directory の上" copied.exception.e.reason builtins.storeDir;
assert import ./layers.nix {
  inherit
    lib
    flakeWith
    expect
    evaluates
    failed
    active
    nesting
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
assert import ./writers.nix {
  inherit
    lib
    flakeWith
    expect
    failed
    active
    nesting
    ;
};
assert import ./hosts.nix {
  inherit
    lib
    load
    entriesOf
    expect
    evaluates
    failed
    nesting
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
