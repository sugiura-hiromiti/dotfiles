# 値の書き手（`nix/loader/writers.nix`）を試す。偽の定義を、偽の上流の option に
# 沿ってたどる。偽の file の module から作った構成では、merge されない 1 つの
# 上流の値を 2 つの file が書くと、assertion が失敗する。ほかの file が
# 書いたものを消すときも、entry の値を上の層が書くのでなければ、同じ
# （`nix/loader/default.nix` の 4.1・4.2）。通れば、`true` を返す。
{
  lib,
  flakeWith,
  expect,
  failed,
  active,
  nesting,
}:
let
  inherit (lib) mkOption types;
  inherit (import ../writers.nix { inherit lib; }) writes;

  declarations = {
    options = {
      assertions = mkOption { type = types.listOf types.raw; };
      # merge されない値と、書き込みの条件。
      shell = mkOption {
        type = types.str;
        default = "upstream";
      };
      condition = mkOption {
        type = types.bool;
        default = false;
      };
      # merge される値。
      packages = mkOption {
        type = types.listOf types.str;
        default = [ ];
      };
      profile = mkOption {
        type = types.lines;
        default = "";
      };
      module = mkOption {
        type = types.deferredModule;
        default = { };
      };
      filesystems = mkOption {
        type = types.coercedTo (types.listOf types.str) (names: lib.genAttrs names (_: true)) (
          types.attrsOf types.bool
        );
        default = { };
      };
      # 部分ごとに、別の値になるもの。
      variables = mkOption {
        type = types.attrsOf types.str;
        default = { };
      };
      services = mkOption {
        type = types.attrsOf (
          types.submodule {
            options = {
              port = mkOption { type = types.port; };
              flags = mkOption {
                type = types.listOf types.str;
                default = [ ];
              };
            };
          }
        );
        default = { };
      };
      settings = mkOption {
        type = types.submodule {
          freeformType = types.attrsOf (types.either types.str (types.attrsOf types.str));
        };
        default = { };
      };
      units = mkOption {
        type = types.attrsOf (
          types.submodule {
            freeformType = types.attrsOf (types.attrsOf (types.either types.str (types.listOf types.str)));
            options.Service.Type = mkOption {
              type = types.str;
              default = "simple";
            };
          }
        );
        default = { };
      };
      font = mkOption {
        type = types.nullOr (
          types.coercedTo types.str (name: { inherit name; }) (
            types.submodule {
              options = {
                name = mkOption { type = types.str; };
                size = mkOption {
                  type = types.int;
                  default = 10;
                };
              };
            }
          )
        );
        default = null;
      };
      extra = mkOption {
        type = types.anything;
        default = { };
      };
      meta = mkOption {
        type = types.attrs;
        default = { };
      };
      # Home Manager の `home.activation` と、`nixpkgs.config` の型。
      activation = mkOption {
        type = types.attrsOf types.str // {
          name = "dagOf";
        };
        default = { };
      };
      nixpkgs = mkOption {
        type = types.attrs // {
          name = "nixpkgs-config";
        };
        default = { };
      };
    };
  };
  evaluate =
    modules:
    lib.evalModules {
      modules = [
        declarations
        nesting
      ]
      ++ modules;
    };

  # `definition`（1 つの module の定義）が書く、merge されない値。
  written =
    definition:
    map (write: lib.showOption write.path) (
      lib.filter (write: !write.merges) (writes (evaluate [ ]).options [ definition ])
    );

  # `modules` と、偽の file `files` の module から作った構成。`files` の
  # 単位は、Feature の `f` と、Program の `p` と、base の `b`。exception が、
  # この 3 つに渡すものも入る。
  configure =
    files: modules:
    let
      inherit (flakeWith { self.lastModifiedDate = "20260602093000"; } files) layers;
      units = [
        (layers.features.f or { })
        (layers.programs.p or { })
        (layers.base.b or { })
      ];
    in
    (evaluate ([ active ] ++ lib.concatMap (unit: unit.common or [ ]) units ++ modules)).config;
  reports = files: modules: failed (configure files modules);
  # file を 1 つずつ持つ、Feature と Program と base の単位。
  feature = module: {
    "layers/features/f/common.nix" = {
      layers.features.f.common = module;
    };
  };
  program = module: {
    "layers/programs/p/common.nix" = {
      layers.programs.p.common = module;
    };
  };
  base = module: {
    "layers/base/b/common.nix" = {
      layers.base.b.common = module;
    };
  };
  writtenTwice =
    option: "`${option}` を `nix/layers/base/b/common.nix`・`nix/layers/programs/p/common.nix` が書いている";
  # `by` の優先度 `priority` の定義が、`other` の定義を消す。
  dropped =
    option: priority: by: other:
    "`${option}` は、`nix/layers/${by}/common.nix` の定義（優先度 ${toString priority}）だけが残り、`nix/layers/${other}/common.nix` の定義が消える";
in
# merge されない値は、その部分までたどる。
assert expect "merge されない値" (written { shell = "a"; }) [ "shell" ];
assert expect "merge される値と、`dotfiles` の option" (written {
  packages = [ "a" ];
  profile = "a";
  module.shell = "a";
  filesystems = [ "btrfs" ];
  services.web.flags = [ "a" ];
  dotfiles.programs.player.volume = 2;
}) [ ];
assert expect "attribute set の、それぞれの key"
  (written {
    variables = {
      A = "a";
      B = "b";
    };
  })
  [
    "variables.A"
    "variables.B"
  ];
assert expect "submodule の option" (written {
  services.web = {
    port = 80;
    flags = [ "a" ];
  };
}) [ "services.web.port" ];
assert expect "freeform の値（either のそれぞれの側）"
  (written {
    settings = {
      name = "a";
      ui.theme = "dark";
    };
  })
  [
    "settings.name"
    "settings.ui.theme"
  ];
assert expect "同じ名前の下に宣言された option の横の、freeform の値"
  (written {
    units.web.Service = {
      Restart = "always";
      Type = "exec";
    };
  })
  [
    "units.web.Service.Restart"
    "units.web.Service.Type"
  ];
assert expect "null" (written { font = null; }) [ "font" ];
assert expect "変換する前の値" (written { font = "Monospace"; }) [ "font" ];
assert expect "変換した後の値" (written { font.size = 12; }) [ "font.size" ];
assert expect "anything の、それぞれの key"
  (written {
    extra = {
      a.b = 1;
      c = [ 1 ];
    };
  })
  [
    "extra.a.b"
    "extra.c"
  ];
assert expect "attrs の、それぞれの key" (written { meta.a.b = 1; }) [ "meta.a" ];
assert expect "dagOf と、nixpkgs の config の、それぞれの key"
  (written {
    activation.a = "a";
    nixpkgs.allowUnfree = true;
  })
  [
    "activation.a"
    "nixpkgs.allowUnfree"
  ];
assert expect "mkMerge・mkOrder・mkOverride と、条件が真の mkIf の中身"
  (written {
    variables = lib.mkMerge [
      (lib.mkBefore { A = "a"; })
      (lib.mkDefault { B = "b"; })
      (lib.mkIf true { C = "c"; })
      (lib.mkIf false { D = "d"; })
    ];
  })
  [
    "variables.A"
    "variables.B"
    "variables.C"
  ];

# 2 つの file が 1 つの値を書くと、優先度がどうでも、assertion が失敗する。
assert expect "書き手が 2 つの値" (reports (
  base { shell = lib.mkDefault "a"; } // program { shell = "b"; }
) [ ]) [ (writtenTwice "shell") ];
assert expect "条件が真の書き込み" (reports (
  base ({ config, ... }: lib.mkIf config.condition { services.web.port = 80; })
  // program { services.web.port = 80; }
) [ { condition = true; } ]) [ (writtenTwice "services.web.port") ];
assert expect "条件が偽の書き込み" (reports (
  base ({ config, ... }: lib.mkIf config.condition { services.web.port = 80; })
  // program { services.web.port = 80; }
) [ ]) [ ];
assert expect "merge される値と、1 つの値の別々の部分" (reports (
  base {
    packages = [ "a" ];
    variables.A = "a";
    services.web.flags = [ "a" ];
  }
  // program {
    packages = [ "b" ];
    variables.B = "b";
    services.web.port = 80;
  }
) [ ]) [ ];
# 優先度で消せるのは、上の層の file が、下の層の file が entry に書いたもの
# だけ。型が黙って置き換える値（`attrs` の key）は、entry でも、書き手が 1 つ。
assert expect "merge される値を、ほかの file が消すとき"
  (reports (
    base {
      packages = lib.mkForce [ "a" ];
      settings = lib.mkDefault { name = "a"; };
      units.web.Service = lib.mkForce { Environment = [ "a" ]; };
    }
    // program {
      packages = [ "b" ];
      settings.ui.theme = "dark";
      units.web.Service.Environment = [ "b" ];
    }
  ) [ ])
  [
    (dropped "packages" 50 "base/b" "programs/p")
    (dropped "settings" 100 "programs/p" "base/b")
    (dropped "units.web.Service.Environment" 50 "base/b" "programs/p")
  ];
assert expect "entry の値を、上の層と下の層が置き換えるとき"
  (reports (
    base {
      options.dotfiles.base.b = {
        size = mkOption { type = types.int; };
        names = mkOption { type = types.listOf types.str; };
        settings = mkOption { type = types.attrs; };
        untyped = mkOption { };
      };
      config.dotfiles.base.b = {
        size = lib.mkDefault 1;
        names = lib.mkForce [ "a" ];
      };
    }
    // program {
      dotfiles.base.b = {
        settings.theme = "light";
        untyped.theme = "light";
      };
    }
    // feature {
      dotfiles.base.b = {
        size = 2;
        names = [ "b" ];
        settings.theme = "dark";
        untyped.theme = "dark";
      };
    }
  ) [ ])
  [
    (dropped "dotfiles.base.b.names" 50 "base/b" "features/f")
    "`dotfiles.base.b.settings.theme` を `nix/layers/features/f/common.nix`・`nix/layers/programs/p/common.nix` が書いている"
    "`dotfiles.base.b.untyped.theme` を `nix/layers/features/f/common.nix`・`nix/layers/programs/p/common.nix` が書いている"
  ];
# 入れ子の構成（上流の `specialisation` など）では、外の構成の module と、
# 入れ子の module の両方を数える。1 つの file が両方で書くのは、1 人の書き手。
assert expect "入れ子の構成の値の書き手"
  (map
    (
      files:
      failed
        (configure (
          base {
            shell = lib.mkDefault "a";
            specialisation.n.configuration = {
              shell = lib.mkForce "b";
              services.web.port = 80;
            };
          }
          // files
        ) [ ]).specialisation.n.configuration
    )
    [
      { }
      (program { services.web.port = 81; })
    ]
  )
  [
    [ ]
    [ (writtenTwice "services.web.port") ]
  ];
# 単位が import する module と、構成の module と、exception の module
# （4.4）は、書き手に数えない。
assert expect "書き手に数えない module" (reports (
  base {
    imports = [ { shell = lib.mkDefault "a"; } ];
    shell = "b";
  }
  // {
    "exception/e/exception.nix" = {
      exception.e = {
        reason = "偽の理由";
        reviewBy = "20260602";
      };
    };
    "exception/e/layers/programs/p/common.nix" = {
      layers.programs.p.common.shell = lib.mkForce "c";
    };
  }
) [ { shell = lib.mkOverride 40 "d"; } ]) [ ];
true
