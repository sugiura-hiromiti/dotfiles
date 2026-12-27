# 値の書き手（`nix/loader/writers.nix`）を試す。偽の定義を、偽の上流の option に
# 沿ってたどる。偽の file の module から作った構成では、merge されない 1 つの
# 上流の値を 2 つの file が書くと、assertion が失敗する。ほかの file が
# 書いたものを消すときも、entry の値を上の層が書くのでなければ、同じ
# （`nix/loader/default.nix` の 4.1・4.2）。通れば、`true` を返す。
{
  lib,
  flakeWith,
  expect,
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
      condition = lib.mkEnableOption "a write under a condition";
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
  # 構成 `config` で、失敗する assertion のメッセージ。
  failed =
    config: map (entry: entry.message) (lib.filter (entry: !entry.assertion) config.assertions);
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
    option:
    "`${option}` is written by `nix/layers/base/b/common.nix`, `nix/layers/programs/p/common.nix`, but a value of an upstream option that does not merge has one writer: one file of the Programs and base (nix/loader/default.nix 4.1).";
  # `by` の優先度 `priority` の定義が、`other` の定義を消す。
  dropped =
    option: priority: by: other:
    "`${option}` is written by `nix/layers/${by}/common.nix` with the priority ${toString priority}, which drops what `nix/layers/${other}/common.nix` writes, but in an upstream option that merges, the definitions of every file stay (nix/loader/default.nix 4.1).";
in
# merge されない値は、その部分までたどる。
assert expect "a value that does not merge" (written { shell = "a"; }) [ "shell" ];
assert expect "values that merge, and the dotfiles options" (written {
  packages = [ "a" ];
  profile = "a";
  module.shell = "a";
  filesystems = [ "btrfs" ];
  services.web.flags = [ "a" ];
  dotfiles.programs.player.volume = 2;
}) [ ];
assert expect "each key of an attribute set"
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
assert expect "an option of a submodule" (written {
  services.web = {
    port = 80;
    flags = [ "a" ];
  };
}) [ "services.web.port" ];
assert expect "a freeform value, on each side of either"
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
assert expect "a freeform value beside an option that is declared below the same name"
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
assert expect "a value before its coercion" (written { font = "Monospace"; }) [ "font" ];
assert expect "a value after its coercion" (written { font.size = 12; }) [ "font.size" ];
assert expect "each key of anything"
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
assert expect "each key of attrs" (written { meta.a.b = 1; }) [ "meta.a" ];
assert expect "each key of dagOf and of the configuration of nixpkgs"
  (written {
    activation.a = "a";
    nixpkgs.allowUnfree = true;
  })
  [
    "activation.a"
    "nixpkgs.allowUnfree"
  ];
assert expect "the content of mkMerge, mkOrder and mkOverride, and of mkIf if its condition holds"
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
assert expect "a value with two writers" (reports (
  base { shell = lib.mkDefault "a"; } // program { shell = "b"; }
) [ ]) [ (writtenTwice "shell") ];
assert expect "a write under a condition that holds" (reports (
  base ({ config, ... }: lib.mkIf config.condition { services.web.port = 80; })
  // program { services.web.port = 80; }
) [ { condition = true; } ]) [ (writtenTwice "services.web.port") ];
assert expect "a write under a condition that does not hold" (reports (
  base ({ config, ... }: lib.mkIf config.condition { services.web.port = 80; })
  // program { services.web.port = 80; }
) [ ]) [ ];
assert expect "values that merge, and different parts of a value" (reports (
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
assert expect "values that merge, which another file would drop"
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
assert expect "values of an entry, which a layer above and a layer below replace"
  (reports (
    base {
      options.dotfiles.base.b = {
        size = mkOption { type = types.int; };
        names = mkOption { type = types.listOf types.str; };
        settings = mkOption { type = types.attrs; };
      };
      config.dotfiles.base.b = {
        size = lib.mkDefault 1;
        names = lib.mkForce [ "a" ];
      };
    }
    // program { dotfiles.base.b.settings.theme = "light"; }
    // feature {
      dotfiles.base.b = {
        size = 2;
        names = [ "b" ];
        settings.theme = "dark";
      };
    }
  ) [ ])
  [
    "`dotfiles.base.b.names` is written by `nix/layers/base/b/common.nix` with the priority 50, which drops what `nix/layers/features/f/common.nix` writes, but in an entry, only a layer above replaces what a file writes (nix/loader/default.nix 4.2)."
    "`dotfiles.base.b.settings.theme` is written by `nix/layers/features/f/common.nix`, `nix/layers/programs/p/common.nix`, but its type keeps only the last definition, without a word, so it has one writer (nix/loader/default.nix 4.1)."
  ];
# 入れ子の構成（上流の `specialisation` など）では、外の構成の module と、
# 入れ子の module の両方を数える。1 つの file が両方で書くのは、1 人の書き手。
assert expect "the writers of a value in a nested configuration"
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
assert expect "modules that are no writers" (reports (
  base {
    imports = [ { shell = lib.mkDefault "a"; } ];
    shell = "b";
  }
  // {
    "exception/e/exception.nix" = {
      exception.e = {
        reason = "a fake reason";
        reviewBy = "20260602";
      };
    };
    "exception/e/layers/programs/p/common.nix" = {
      layers.programs.p.common.shell = lib.mkForce "c";
    };
  }
) [ { shell = lib.mkOverride 40 "d"; } ]) [ ];
true
