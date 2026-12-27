# flake 側の層（`nix/loader/layers.nix`）を、偽の file で試す。単位の file が
# 何を書き、何を受け取り、何を読むか。単位の module が、構成の中で、
# 何を受け取り、宣言し、書き、読むか（`nix/loader/configuration.nix`）。
# 何が評価を止めるか（`nix/loader/default.nix` の 3・4.1・4.2・4.3）。
# 通れば、`true` を返す。
#
# `default.nix` と同じく、`kept` は、規則を守る偽の file。規則を破る例は、
# どれも、file を置き換えるか加える。
{
  lib,
  flakeWith,
  expect,
  evaluates,
  active,
  nesting,
  definitions,
}:
let
  # 偽の input。`self` と、file が名前で挙げるもの 1 つ。後のほうは、
  # 上流の module を持つ。その module は、option を宣言し、引数を渡す。
  inputs = {
    self = {
      outPath = "/source";
      outputs.output = "output";
    };
    upstream = {
      outPath = "/upstream";
      value = "upstream";
      module = {
        _file = "/upstream/module.nix";
        options.upstream = lib.mkOption { default = "upstream"; };
        config._module.args.given = "given";
      };
    };
  };
  flake = flakeWith inputs;

  kept = {
    "library/shared.nix" = {
      library.shared.value = "library";
    };
    # 一番下の層の単位。上の層の単位が、これを読む。
    "layers/base/b/values.nix" = {
      layers.base.b.values.value = "base";
    };
    # 1 つの file に書く option と、option の名前の directory の file に分けて
    # 書く option。
    "layers/programs/p/home.nix" = {
      layers.programs.p.home.seen = [ "home" ];
    };
    "layers/programs/p/nixos/first.nix" = {
      layers.programs.p.nixos.seen = [ "first" ];
    };
    "layers/programs/p/nixos/second.nix" = {
      layers.programs.p.nixos.seen = [ "second" ];
    };
    # 構成の中の module。単位の entry に option を宣言し、上流の module を
    # import する。上流の module は、自分の option を宣言する。
    # 書くのは、自分の entry と、下の層の entry と、Program なので、
    # 上流の option。上流の module が渡す引数を受け取る。
    "layers/programs/p/common.nix" =
      { upstream, ... }:
      {
        layers.programs.p.common =
          { given, ... }:
          {
            imports = [ upstream.module ];
            options.dotfiles.programs.p.given = lib.mkOption { };
            config = {
              dotfiles.programs.p.given = given;
              dotfiles.base.b.given = given;
              upstream = given;
            };
          };
      };
    # file が受け取るものと、flake 側から読むもの。
    "layers/programs/p/values.nix" =
      {
        lib,
        config,
        upstream,
      }:
      {
        layers.programs.p.values = {
          config = lib.attrNames config;
          layers = lib.attrNames config.layers;
          library = config.library.shared.value;
          below = config.layers.base.b.values.value;
          inherit (upstream) value;
        };
      };
    # `p` を読む、同じ層の単位と、上の層の単位。
    "layers/programs/q/values.nix" =
      { config, ... }:
      {
        layers.programs.q.values.beside = config.layers.programs.p.values.below;
      };
    "layers/hosts/h/values.nix" =
      { config, ... }:
      {
        layers.hosts.h.values.below = config.layers.programs.p.values.below;
      };
  };
  passing = flake kept;
  # `kept` に `files` を加えるか置き換えたとき、`layers` の `path`
  # （`"programs.p.home"` など）を読むと止まるか。
  # `path` は `kept` にあるものに限り、綴りを間違えた path を通さない。
  stops =
    files: path:
    let
      at = lib.splitString "." path;
    in
    lib.hasAttrByPath at passing.layers
    && !evaluates (lib.getAttrFromPath at (flake (kept // files)).layers);
  # `kept` に `files` を加えるか置き換えて、`path` の class
  # （`"programs.p.common"` など）から作った構成。構成と同じように、
  # `assertions` と、入れ子の構成を宣言する。宣言のない option に module が
  # 書くものは、無視する。
  configure =
    files: path:
    lib.evalModules {
      modules = lib.getAttrFromPath (lib.splitString "." path) (flake (kept // files)).layers ++ [
        active
        nesting
        {
          options.assertions = lib.mkOption {
            type = lib.types.listOf lib.types.raw;
            default = [ ];
          };
          config._module.check = false;
        }
      ];
    };
  # `layer` の単位 `name` の、class `common` の module の引数から、
  # `read` が取り出すもの。構成には、上流の module と、
  # 読む相手の option がある。option は、上の層と、同じ層と、
  # 下の層の entry と、`dotfiles` の、層でない部分に 1 つずつあり、値は、
  # その場所の名前。system の中の Home と、入れ子の構成にも、同じように
  # option がある。構成は、system が、埋め込む Home に渡すのと同じように、
  # `osConfig` を渡す。module は、読んだものを、base の entry に書く。
  # base には、どの層の単位も書ける。
  reads =
    layer: name: read:
    (lib.evalModules {
      specialArgs.osConfig = "system";
      modules =
        (flake (
          kept
          // {
            "layers/${layer}/${name}/common.nix" = {
              layers.${layer}.${name}.common = lib.mirrorFunctionArgs read (arguments: {
                dotfiles.base.b.read = read arguments;
              });
            };
          }
        )).layers.${layer}.${name}.common
        ++ [
          inputs.upstream.module
          active
          {
            options = {
              assertions = lib.mkOption { type = lib.types.listOf lib.types.raw; };
              dotfiles = {
                hosts.h.given = lib.mkOption { default = "hosts"; };
                features.g.given = lib.mkOption { default = "features"; };
                programs.q.given = lib.mkOption {
                  type = lib.types.str;
                  default = "programs";
                };
                base.b.read = lib.mkOption { };
                other.given = lib.mkOption { default = "other"; };
              };
              home-manager.users = lib.mkOption {
                default.a = {
                  dotfiles.features.g.given = "features";
                  dotfiles.programs.q.given = "programs";
                  upstream = "upstream";
                };
              };
              specialisation = lib.mkOption {
                default.n.configuration = {
                  dotfiles.features.g.given = "features";
                  upstream = "upstream";
                };
              };
            };
          }
        ];
    }).config.dotfiles.base.b.read;
  # `configuration` で失敗する assertion の、メッセージ。
  failed =
    configuration:
    map (assertion: assertion.message) (
      lib.filter (assertion: !assertion.assertion) configuration.config.assertions
    );
  # base の単位 `c` が、上流の module を import し、入れ子の構成に `module` を
  # 渡したときの、その構成。
  nested =
    module:
    (configure {
      "layers/base/c/common.nix" =
        { upstream, ... }:
        {
          layers.base.c.common = {
            imports = [ upstream.module ];
            specialisation.n.configuration = module;
          };
        };
    } "base.c.common").config.specialisation.n.configuration;
  # `module` を、`layer` の単位 `name` の、class `common` の module にすると、
  # 構成が止まるか。
  stopsConfiguration =
    layer: name: module:
    !evaluates (
      lib.attrNames
        (configure {
          "layers/${layer}/${name}/common.nix" = {
            layers.${layer}.${name}.common = module;
          };
        } "${layer}.${name}.common").options
    );
  # `kept` に、単位の option をどれも指さない `.nix` を加えたもの。
  # 仕組みは、こういう file を読まない。`p` に 1 つ加え、こういう file だけの
  # 単位 `s` も加える。
  strayed = flake (
    kept
    // {
      "layers/programs/p/hom.nix" = import (builtins.toFile "unparsed.nix" "{ layers = ");
      "layers/programs/s/hom.nix" = { };
    }
  );
  # `kept` に道具 `t` を加えたときの、その道具。`files` は、道具の file で、
  # 名前は、道具より下の path。`values` がなければ、補う。
  tool =
    files:
    (flake (
      kept
      // lib.mapAttrs' (path: lib.nameValuePair "layers/tools/t/${path}") (
        {
          "values.nix" = {
            layers.tools.t.values = { };
          };
        }
        // files
      )
    )).layers.tools.t;
  # `kept` に、引数と同じ名前の input を加えたもの。
  hiding = flakeWith (inputs // { lib = { }; }) kept;
  # `kept` に、構文エラーのある class の file と、評価できない `values` の
  # file を加えたもの。`values` の横には、class の file もある。
  broken = flake (
    kept
    // {
      "layers/programs/p/home.nix" = import (builtins.toFile "unparsed.nix" "{ layers = ");
      "layers/programs/q/home.nix" = {
        layers.programs.q.home = { };
      };
      "layers/programs/q/values.nix" = throw "a file that does not evaluate";
    }
  );
in
# 4.1：file は、自分の path が指す option を書く。class は、file ごとに 1 つの
# module を持ち、module の場所は、その file。
assert expect "a class in one file" (definitions passing.layers.programs.p.home) [
  {
    file = "nix/layers/programs/p/home.nix";
    value = [ "home" ];
  }
];
assert expect "a class in the files of its directory" (definitions passing.layers.programs.p.nixos)
  [
    {
      file = "nix/layers/programs/p/nixos/first.nix";
      value = [ "first" ];
    }
    {
      file = "nix/layers/programs/p/nixos/second.nix";
      value = [ "second" ];
    }
  ];
assert expect "a class without files" passing.layers.programs.p.darwin [ ];
# 4.1：file は、ほかに何も書けない。
assert stops {
  "layers/programs/p/home.nix" = {
    layers.programs.p.home = { };
    other = { };
  };
} "programs.p.home";
assert stops {
  "layers/programs/p/values.nix" = {
    layers.programs.p.home = { };
  };
} "programs.p.values";
assert stops {
  "layers/programs/p/values.nix" = {
    layers.programs.q.values = { };
  };
} "programs.p.values";
# 4.1：単位の `.nix` のうち、単位の option をどれも指さないものは、
# その単位と、それを読むものを止める。単位の名前は、それでも並ぶ。
# 止めないと、仕組みが読まない file が、黙って捨てられてしまう。
# `interface` は止めない。Host のものは、すべての構成の一覧を作るのに使うので、
# 止めると、ほかの Host の構成まで止まる（4.3）。
assert !evaluates strayed.layers.programs.p.home;
assert evaluates strayed.layers.programs.p.interface;
assert !evaluates strayed.layers.programs.s;
assert expect "a unit of a stray file is listed" (lib.attrNames strayed.layers.programs) [
  "p"
  "q"
  "s"
];
assert !evaluates strayed.layers.programs.q.values;
assert evaluates strayed.layers.base.b.values;
assert stops { "layers/programs/p/data/a.nix" = { }; } "programs.p.values";
# 4.1：道具は、構成に module を渡さない。構成から出力を作るものだから。
assert evaluates (tool { }).values;
assert
  !evaluates
    (tool {
      "common.nix" = {
        layers.tools.t.common = { };
      };
    }).values;
# 4.1：道具の出力の file と、単位のテストの file は、自分と同じ名前の項目を
# 書く。
assert evaluates
  (tool {
    "apps/a.nix" = {
      layers.tools.t.apps.a = _: { };
    };
  }).apps.a;
assert
  !evaluates
    (tool {
      "apps/a.nix" = {
        layers.tools.t.apps.b = _: { };
      };
    }).apps.a;
# 4.1：どの単位にも入らない `.nix` は、`nix/` の下のどこにあっても、
# すべての層を止める。止めないのは、単位ではない library と、ほかを直すのに
# 使う道具だけ（4.3）。
assert expect "the files outside every unit that stop something else" (lib.filter
  (
    path:
    let
      outside = flake (kept // { ${path} = { }; });
    in
    lib.any (layer: evaluates outside.layers.${layer} != (layer == "tools")) (
      lib.attrNames outside.layers
    )
    || !evaluates outside.library.shared
  )
  [
    "stray.nix"
    "exceptions/e/exception.nix"
    "layers/stray.nix"
    "layers/programs/stray.nix"
    "layers/unknown/u/home.nix"
  ]
) [ ];
# 4.1：構成の中で、単位の module が option を宣言できるのは、
# 単位の entry（`dotfiles.<層>.<名前>`）の中だけ。上流にも、
# ほかの entry にも、自分の entry より上にも、宣言できない。
# module が、attribute set でも、関数でも、path でも、同じ。import する module
# （上流の module など）は、自分の option を宣言する。
assert expect "what a module of a unit declares"
  (
    let
      inherit (configure { } "programs.p.common") config;
    in
    {
      inherit (config.dotfiles.programs.p) given;
      inherit (config) upstream;
    }
  )
  {
    given = "given";
    upstream = "given";
  };
assert stopsConfiguration "programs" "p" { options.upstream = lib.mkOption { }; };
assert stopsConfiguration "programs" "p" (_: {
  options.dotfiles.programs.q.given = lib.mkOption { };
});
assert stopsConfiguration "programs" "p" (
  builtins.toFile "above.nix" ''{ options.dotfiles.programs = { _type = "option"; }; }''
);
# 4.1：Host は、option を宣言できない。entry がないから。
assert stopsConfiguration "hosts" "h" { options.dotfiles.hosts.h.given = lib.mkOption { }; };
# 4.2：Host と Feature は、module を import することも、
# 無効にすることもできない。できると、Program と base の entry を通らない
# 近道になる。
assert !stopsConfiguration "features" "f" { dotfiles.programs.p.given = 1; };
assert expect "the modules that a Host or a Feature reaches" (lib.filter
  (key: !stopsConfiguration "features" "f" { ${key} = [ { } ]; })
  [
    "imports"
    "require"
    "disabledModules"
  ]
) [ ];
assert stopsConfiguration "hosts" "h" { imports = [ { } ]; };
# 4.1・4.2：構成の中で、単位の module が書けるのは、自分の entry と、
# 下の層の entry。Program と base は、上流の option も書ける。
# ほかの場所に書くと、file と、書いた場所の名前を挙げた assertion が失敗する。
# ほかの場所は、同じ層のほかの単位の entry、上の層の entry、`dotfiles` の、
# 層でない部分、module system 自身の `_module`。Host と Feature では、
# 上流の option も（`config` の横に書く `meta` も）。書き込みを囲む条件は、
# 評価しない。
assert expect "what a module of a Program writes" (failed (configure { } "programs.p.common")) [ ];
assert expect "what a module of a Program writes of the module system"
  (failed (
    configure {
      "layers/programs/p/common.nix" = {
        layers.programs.p.common._module.args.given = 1;
      };
    } "programs.p.common"
  ))
  [
    "nix/layers/programs/p/common.nix writes `_module`, but a module of a unit writes only its own entry, `dotfiles.programs.p`, the entries of the layers below its own, and, in a Program or base, the upstream options (nix/loader/default.nix 4.1 and 4.2)."
  ];
assert expect "what a module of a Host writes"
  (failed (
    configure {
      "layers/hosts/h/common.nix" = {
        layers.hosts.h.common.dotfiles = {
          hosts.h.given = 1;
          features.f.given = 1;
          programs.p.given = 1;
          base.b.given = 1;
        };
      };
    } "hosts.h.common"
  ))
  [
    "nix/layers/hosts/h/common.nix writes `dotfiles.hosts.h`, but a module of a unit writes only the entries of the layers below its own, and, in a Program or base, the upstream options (nix/loader/default.nix 4.1 and 4.2)."
  ];
assert expect "what a module of a Feature writes"
  (failed (
    configure {
      "layers/features/f/common.nix" = {
        layers.features.f.common = {
          meta.given = 1;
          config = lib.mkIf false (
            lib.mkMerge [
              {
                dotfiles.features.f.given = 1;
                dotfiles.programs.p.given = 1;
              }
              {
                dotfiles = lib.mkForce {
                  features.g.given = 1;
                  hosts.h.given = 1;
                  other = 1;
                };
                upstream = 1;
              }
            ]
          );
        };
      };
    } "features.f.common"
  ))
  [
    "nix/layers/features/f/common.nix writes `dotfiles.features.g`, `dotfiles.hosts.h`, `dotfiles.other`, `meta`, `upstream`, but a module of a unit writes only its own entry, `dotfiles.features.f`, the entries of the layers below its own, and, in a Program or base, the upstream options (nix/loader/default.nix 4.1 and 4.2)."
  ];
assert expect "what a module of base writes in another unit of its layer"
  (failed (
    configure {
      "layers/base/c/common.nix" = {
        layers.base.c.common.dotfiles.base.b.given = 1;
      };
    } "base.c.common"
  ))
  [
    "nix/layers/base/c/common.nix writes `dotfiles.base.b`, but a module of a unit writes only its own entry, `dotfiles.base.c`, the entries of the layers below its own, and, in a Program or base, the upstream options (nix/loader/default.nix 4.1 and 4.2)."
  ];
# 4.2：system の中の Home には、どの単位も書けない。Home には、単位の
# Home の module が届く。
assert expect "what a module of base writes of the Homes in a system"
  (failed (
    configure {
      "layers/base/c/common.nix" = {
        layers.base.c.common.home-manager.sharedModules = [ { } ];
      };
    } "base.c.common"
  ))
  [
    "nix/layers/base/c/common.nix writes `home-manager`, but the mechanism gives the Homes in a system their modules: what a unit sets in a Home stands in the `home.nix` of that unit (nix/loader/default.nix 4.2)."
  ];
# 4.2・4.3：`nixpkgs` は、どの単位の `pkgs` も決める。Program は書けず、
# base も、package を取り替えることはできない。
assert expect "what a module of a Program writes of the packages"
  (failed (
    configure {
      "layers/programs/p/common.nix" = {
        layers.programs.p.common.nixpkgs.config.allowUnfree = true;
      };
    } "programs.p.common"
  ))
  [
    "nix/layers/programs/p/common.nix writes `nixpkgs`, but that decides the packages of every unit, before the mechanism knows which Programs are active, so only base writes it (nix/loader/default.nix 4.2)."
  ];
assert expect "what a module of base writes of the packages"
  (failed (
    configure {
      "layers/base/c/common.nix" = {
        layers.base.c.common.nixpkgs = {
          config = {
            allowUnfree = true;
            packageOverrides = _: { };
          };
          overlays = [ ];
        };
      };
    } "base.c.common"
  ))
  [
    "nix/layers/base/c/common.nix writes `nixpkgs.config.packageOverrides`, `nixpkgs.overlays`, but that changes packages for every unit, and no argument of a file shows it (nix/loader/default.nix 4.3). A file that needs a changed package changes it where it uses it, with `override` or `overrideAttrs`. A repair that upstream will make unnecessary is an exception (4.4)."
  ];
# 4.1・4.2：断られた書き込みは、構成に届かない。届くと、assertion より先に、
# module system のエラー（値の衝突や、評価の循環）が出る。
assert expect "a write that is refused has no effect"
  (configure {
    "layers/programs/p/common.nix" =
      { upstream, ... }:
      {
        layers.programs.p.common =
          { given, ... }:
          {
            imports = [ upstream.module ];
            _module.args.given = 1;
            upstream = given;
          };
      };
  } "programs.p.common").config.upstream
  "given";
# 4.1・4.2：入れ子の構成（上流の `specialisation` など）に渡す module も、
# 同じ規則を守る。
assert expect "a module of a nested configuration" (nested { upstream = "nested"; }).upstream
  "nested";
assert expect "what a module of a nested configuration writes"
  (failed {
    config = nested (_: {
      dotfiles.programs.q.given = 1;
    });
  })
  [
    "nix/layers/base/c/common.nix writes `dotfiles.programs.q`, but a module of a unit writes only its own entry, `dotfiles.base.c`, the entries of the layers below its own, and, in a Program or base, the upstream options (nix/loader/default.nix 4.1 and 4.2)."
  ];
assert
  !evaluates (nested ({ config, ... }: { upstream = config.dotfiles.programs.q.active; })).upstream;
# 4.2：構成の中で、単位の module が読めるのは、同じ層と下の層の entry。
# Program と base は、上流の option も読める。上の層の entry と、
# `dotfiles` の、層でない部分と、`_module` を読むと、構成が止まる。
# Host と Feature では、上流の option も。
assert expect "what a module of a Feature reads"
  (reads "features" "f" (
    { config, ... }:
    [
      config.dotfiles.features.g.given
      config.dotfiles.programs.q.given
    ]
  ))
  [
    "features"
    "programs"
  ];
assert expect "what a module of a Program reads" (reads "programs" "p" (
  { config, ... }: config.upstream
)) "upstream";
assert !evaluates (reads "features" "f" ({ config, ... }: config.dotfiles.hosts.h.given));
assert !evaluates (reads "features" "f" ({ config, ... }: config.upstream));
assert !evaluates (reads "programs" "p" ({ config, ... }: config.dotfiles.other.given));
assert !evaluates (reads "programs" "p" ({ config, ... }: config._module.args.given));
# 4.2：system の中の Home から読めるのは、同じ層と下の層の entry だけ。
# 入れ子の構成からは、外の構成と同じものが読める。
assert expect "what a module of a Program reads of a Home in a system" (reads "programs" "p" (
  { config, ... }: config.home-manager.users.a.dotfiles.programs.q.given
)) "programs";
assert
  !evaluates (
    reads "programs" "p" ({ config, ... }: config.home-manager.users.a.dotfiles.features.g.given)
  );
assert !evaluates (reads "programs" "p" ({ config, ... }: config.home-manager.users.a.upstream));
assert expect "what a module of a Program reads of a nested configuration" (reads "programs" "p" (
  { config, ... }: config.specialisation.n.configuration.upstream
)) "upstream";
assert
  !evaluates (
    reads "programs" "p" (
      { config, ... }: config.specialisation.n.configuration.dotfiles.features.g.given
    )
  );
# 4.3：`options` は、同じ場所の option の、型だけを見せる。値を見せると、
# `config` の規則を迂回できる。
assert expect "what a module reads of an option" (reads "programs" "p" (
  { options, ... }: options.dotfiles.programs.q.given.type.name
)) "str";
assert
  !evaluates (reads "programs" "p" ({ options, ... }: options.dotfiles.programs.q.given.value));
assert !evaluates (reads "features" "f" ({ options, ... }: options.upstream.type.name));
# 4.3：単位の module が受け取るのは、名前で挙げた引数だけ。
# `config`・`lib`・`options`・`pkgs` と、input を受け取った単位では、
# その input の module が渡すもの。Home を包む system（`osConfig`）は、
# 既定値があっても受け取れない。
assert expect "the arguments of a module" (reads "programs" "p" (
  { lib, ... }@arguments: lib.attrNames arguments
)) [ "lib" ];
assert expect "an argument of an input that the unit takes" (reads "programs" "p" (
  { given, ... }: given
)) "given";
assert !evaluates (reads "programs" "q" ({ given, ... }: given));
assert
  !evaluates (
    reads "programs" "p" (
      {
        osConfig ? null,
        ...
      }:
      osConfig
    )
  );
# 4.2・4.3：file が受け取るのは、名前で挙げた `lib` と `config` と input。
# 読めるのは、library と、同じ層と下の層の単位。
assert expect "what a file gets and reads" passing.layers.programs.p.values {
  config = [
    "layers"
    "library"
  ];
  layers = [
    "base"
    "features"
    "hosts"
    "programs"
    "tools"
  ];
  library = "library";
  below = "base";
  value = "upstream";
};
assert expect "a unit beside" passing.layers.programs.q.values.beside "base";
assert expect "a unit above" passing.layers.hosts.h.values.below "base";
# 4.2：flake 側で、単位は、自分のものをすべて読める。ほかの単位から
# 読めるのは、`values` と module だけ。
assert
  !stops {
    "layers/programs/q/values.nix" =
      { config, ... }:
      {
        layers.programs.q.values = {
          inherit (config.layers.programs.q) interface tests;
          modules = lib.length config.layers.programs.p.home;
        };
      };
  } "programs.q.values";
assert expect "what a unit reads of another" (lib.filter
  (
    option:
    !stops {
      "layers/programs/q/values.nix" =
        { config, ... }:
        {
          layers.programs.q.values.beside = config.layers.programs.p.${option};
        };
    } "programs.q.values"
  )
  [
    "interface"
    "tests"
  ]
) [ ];
# 4.2：単位は、上の層を読めない。単位のない層でも、同じ。
assert stops {
  "layers/programs/p/values.nix" =
    { config, ... }:
    {
      layers.programs.p.values.above = config.layers.features;
    };
} "programs.p.values";
# 4.3：file が受け取るのは、`lib` と、`config` と、`self` を除く
# input のうち、名前で挙げたものだけ。ほかの引数は、既定値があっても止まる。
assert stops {
  "layers/programs/p/values.nix" = { self, ... }: { layers.programs.p.values = self; };
} "programs.p.values";
assert stops {
  "layers/programs/p/values.nix" = { inputs, ... }: { layers.programs.p.values = inputs; };
} "programs.p.values";
assert stops {
  "layers/programs/p/values.nix" =
    {
      pkgs ? { },
    }:
    {
      layers.programs.p.values = pkgs;
    };
} "programs.p.values";
# 4.3：道具は、リポジトリの source と、flake の出力も受け取り、構成も読む。
# 構成から出力を作るため。ほかの層の単位は、どれも受け取れない（構成を
# 読めないことは、上の `config` が示す）。
assert expect "what a file of a tool gets"
  (tool {
    "values.nix" =
      {
        config,
        outputs,
        source,
      }:
      {
        layers.tools.t.values = {
          config = lib.attrNames config;
          inherit outputs source;
        };
      };
  }).values
  {
    config = [
      "configurations"
      "layers"
      "library"
    ];
    outputs.output = "output";
    source = "/source";
  };
assert stops {
  "layers/hosts/h/values.nix" = { source, ... }: { layers.hosts.h.values = { inherit source; }; };
} "hosts.h.values";
assert stops {
  "layers/hosts/h/values.nix" = { outputs, ... }: { layers.hosts.h.values = outputs; };
} "hosts.h.values";
# 4.3：引数と同じ名前の input は、その引数に隠れてしまう。だから、
# 単位を止める。library は止めない。
assert !evaluates hiding.layers.programs.p.values;
assert evaluates hiding.library.shared;
# 4.3：評価できない file は、それを読む評価だけを止める。class の module の
# 数は、file を読まなくても分かる。
assert expect "a class file that does not parse is counted"
  (lib.length broken.layers.programs.p.home)
  1;
assert evaluates broken.layers.programs.p.nixos;
assert evaluates broken.layers.programs.p.values;
assert evaluates broken.layers.programs.q.home;
assert !evaluates broken.layers.programs.q.values;
assert evaluates broken.layers.base.b.values;
true
