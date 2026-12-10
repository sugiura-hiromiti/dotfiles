# The writer rule of the Program and base layers (`nix/lib/upstream-writers.nix`):
# a value outside `dotfiles` that does not merge has one writer. Fake
# definitions are followed through fake upstream options, and wrapped fake
# modules are evaluated with them.
{ lib, pkgs }:
let
  inherit (lib) mkOption types;
  layers = import ../../lib/layer-module.nix { inherit lib; };
  inherit (import ../../lib/upstream-writers.nix { inherit lib; }) writes;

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

  expect =
    name: actual: expected:
    lib.assertMsg (
      actual == expected
    ) "meta-upstream-writers: ${name}: got ${builtins.toJSON actual}, not ${builtins.toJSON expected}";

  # The values that the definitions of one module write.
  written = definitions: map lib.showOption (writes (evaluate [ ]).options definitions);

  # Wrapped modules in fake files, and what stops their evaluation.
  base = module: layers.base (lib.setDefaultModuleLocation "/fake/base.nix" module);
  program = module: layers.program "player" (lib.setDefaultModuleLocation "/fake/program.nix" module);
  reports =
    modules:
    map (entry: entry.message) (
      lib.filter (entry: !entry.assertion) (evaluate modules).config.assertions
    );
  writtenTwice =
    option:
    "${option} is written by Program module '/fake/program.nix' and base module '/fake/base.nix'; a value that does not merge has one owner.";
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

# Two writers of one value stop the evaluation, whatever their priorities.
assert expect "a value with two writers" (reports [
  (base { shell = lib.mkDefault "a"; })
  (program { shell = "b"; })
]) [ (writtenTwice "shell") ];
assert expect "a write under a condition that holds" (reports [
  (base ({ config, ... }: lib.mkIf config.condition { services.web.port = 80; }))
  (program { services.web.port = 80; })
  { condition = true; }
]) [ (writtenTwice "services.web.port") ];
assert expect "a write under a condition that does not hold" (reports [
  (base ({ config, ... }: lib.mkIf config.condition { services.web.port = 80; }))
  (program { services.web.port = 80; })
]) [ ];
assert expect "values that merge, and different parts of a value" (reports [
  (base {
    packages = [ "a" ];
    variables.A = "a";
    services.web.flags = [ "a" ];
  })
  (program {
    packages = [ "b" ];
    variables.B = "b";
    services.web.port = 80;
  })
]) [ ];
# A module outside the Program and base layers, such as a deployment, is not
# counted, and a file is one writer.
assert expect "a module that is not wrapped, and two writes in one file" (reports [
  (base {
    imports = [ { shell = lib.mkDefault "a"; } ];
    shell = "b";
  })
  { shell = lib.mkForce "c"; }
]) [ ];
pkgs.runCommandLocal "meta-upstream-writers" { } ''touch "$out"''
