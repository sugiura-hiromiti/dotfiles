# The writers of the upstream options (`nix/loader/writers.nix`): fake
# definitions are followed through fake upstream options, and a configuration
# with the modules of fake files fails an assertion when two of the files
# write one value that does not merge (nix/loader/default.nix 4.1). It gives
# `true`.
{
  lib,
  flakeWith,
  expect,
}:
let
  inherit (lib) mkOption types;
  inherit (import ../writers.nix { inherit lib; }) writes;

  declarations = {
    options = {
      assertions = mkOption { type = types.listOf types.raw; };
      # A value that does not merge, and the condition of a write.
      shell = mkOption {
        type = types.str;
        default = "upstream";
      };
      condition = lib.mkEnableOption "a write under a condition";
      # Values that merge.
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
      # Values with parts of their own.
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
    };
  };
  evaluate = modules: lib.evalModules { modules = [ declarations ] ++ modules; };

  # The values that `definition`, of one module, writes.
  written = definition: map lib.showOption (writes (evaluate [ ]).options [ definition ]);

  # The messages of the assertions that fail in a configuration with `modules`
  # and with the modules of the fake files `files`: a Program `p`, a base unit
  # `b`, and what an exception gives them.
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
        (evaluate (lib.concatMap (unit: unit.common or [ ]) units ++ modules)).config.assertions
    );
  # A Program and a base unit, each of one file.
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
# A value that does not merge is followed down to its parts.
assert expect "a value that does not merge" (written { shell = "a"; }) [ "shell" ];
assert expect "values that merge, and the dotfiles options" (written {
  packages = [ "a" ];
  profile = "a";
  module.shell = "a";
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

# Two files that write one value fail an assertion, whatever the priorities.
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
# A module that a unit imports, one of the configuration, and one of an
# exception (4.4) are no writers.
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
