# 上流の option の書き手（`nix/loader/writers.nix`）を試す。偽の定義を、
# 偽の上流の option に沿ってたどる。偽の file の module から作った構成では、
# merge されない 1 つの値を 2 つの file が書くと、assertion が失敗する
# （`nix/loader/default.nix` の 4.1）。通れば、`true` を返す。
{
  lib,
  flakeWith,
  expect,
  active,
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
            freeformType = types.attrsOf (types.attrsOf types.str);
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
  evaluate = modules: lib.evalModules { modules = [ declarations ] ++ modules; };

  # `definition`（1 つの module の定義）が書く値。
  written = definition: map lib.showOption (writes (evaluate [ ]).options [ definition ]);

  # `modules` と、偽の file `files` の module から作った構成で、
  # 失敗する assertion のメッセージ。`files` の単位は、Program の `p` と、
  # base の `b`。exception が、この 2 つに渡すものも入る。
  reports =
    files: modules:
    let
      inherit (flakeWith { self.lastModifiedDate = "20260602093000"; } files) layers;
      units = [
        (layers.programs.p or { })
        (layers.base.b or { })
      ];
    in
    map (entry: entry.message) (
      lib.filter (entry: !entry.assertion)
        (evaluate ([ active ] ++ lib.concatMap (unit: unit.common or [ ]) units ++ modules))
        .config.assertions
    );
  # file を 1 つずつ持つ、Program と base の単位。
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
