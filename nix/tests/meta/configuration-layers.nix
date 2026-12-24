# The modules that the old assembly takes from the layers
# (`nix/configurations/layers.nix`). The mechanism (`nix/loader/load.nix`)
# reads fake files, and the modules that a target gets are evaluated with
# fake options.
{ lib, pkgs }:
let
  layerModules = import ../../configurations/layers.nix { inherit lib; };

  # The flake side that the mechanism makes of `files`, by their paths below
  # `nix/`.
  flake =
    files:
    (lib.evalModules {
      modules = [
        (import ../../loader/load.nix { inherit lib; } {
          inputs.self.lastModifiedDate = "20260602093000";
          entries = lib.mapAttrs (path: value: {
            file = "nix/${path}";
            inherit value;
          }) files;
        })
      ];
    }).config;

  declarations = {
    options = {
      assertions = lib.mkOption { type = lib.types.listOf lib.types.raw; };
      # What reaches the configuration.
      seen = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
      };
      # A Program, which base neither reads nor writes.
      dotfiles.programs.player.enable = lib.mkEnableOption "a fake Program";
      # An upstream value that does not merge.
      zone = lib.mkOption {
        type = lib.types.str;
        default = "upstream";
      };
    };
  };
  # The configuration of `target` with the modules that `files` give it.
  evaluate =
    target: files:
    lib.evalModules {
      modules = [ declarations ] ++ layerModules (flake files).layers target;
    };
  seen = target: files: lib.sort lib.lessThan (evaluate target files).config.seen;
  # The messages of the assertions that fail.
  reports =
    target: files:
    map (entry: entry.message) (
      lib.filter (entry: !entry.assertion) (evaluate target files).config.assertions
    );
  evaluates = value: (builtins.tryEval (builtins.deepSeq value true)).success;

  expect =
    name: actual: expected:
    lib.assertMsg (actual == expected)
      "meta-configuration-layers: ${name}: got ${builtins.toJSON actual}, not ${builtins.toJSON expected}";

  kept = {
    "layers/base/u/common.nix" = {
      layers.base.u.common.seen = [ "u common" ];
    };
    "layers/base/u/home.nix" = {
      layers.base.u.home.seen = [ "u home" ];
    };
    "layers/base/u/nixos.nix" = {
      layers.base.u.nixos.seen = [ "u nixos" ];
    };
    "layers/base/u/darwin.nix" = {
      layers.base.u.darwin.seen = [ "u darwin" ];
    };
    "layers/base/w/nixos.nix" = {
      layers.base.w.nixos.seen = [ "w nixos" ];
    };
    "layers/base/w/values.nix" = {
      layers.base.w.values.seen = [ "w values" ];
    };
  };
  # `kept` with the unit `r`, whose class nixos is `module`.
  withModule =
    module:
    kept
    // {
      "layers/base/r/nixos.nix" = {
        layers.base.r.nixos = module;
      };
    };
  # A module that reads the Program.
  reading =
    { config, ... }:
    {
      seen = [ (lib.boolToString config.dotfiles.programs.player.enable) ];
    };
  # `kept` with a unit `a` and an exception `e` that both write `zone`. The
  # module of the exception reads the Program too.
  excepted = kept // {
    "layers/base/a/nixos.nix" = {
      layers.base.a.nixos.zone = "body";
    };
    "exception/e/exception.nix" = {
      exception.e = {
        reason = "a fake reason";
        reviewBy = "20260602";
      };
    };
    "exception/e/layers/base/a/nixos.nix" = {
      layers.base.a.nixos = args: reading args // { zone = lib.mkForce "exception"; };
    };
  };
in
# A target gets the modules of its class and of `common`, of each unit of the
# base layer.
assert expect "the modules of a Home" (seen "home" kept) [
  "u common"
  "u home"
];
assert expect "the modules of a NixOS system" (seen "nixos" kept) [
  "u common"
  "u nixos"
  "w nixos"
];
assert expect "the modules of a Darwin system" (seen "darwin" kept) [
  "u common"
  "u darwin"
];
# A module of the base layer gets the rules of its layer
# (`nix/lib/layer-module.nix`): reading a Program stops, writing one is
# reported with its file, and each file is a writer of the values that do not
# merge (`nix/lib/upstream-writers.nix`). The rules of the mechanism
# (`nix/loader/configuration.nix`) report the write too.
assert !evaluates (seen "nixos" (withModule reading));
assert expect "a module of the base layer that writes a Program"
  (reports "nixos" (withModule {
    dotfiles.programs.player.enable = true;
  }))
  [
    "base module 'nix/layers/base/r/nixos.nix': dotfiles.programs.player is written; only Hosts and Features write it."
    "nix/layers/base/r/nixos.nix writes `dotfiles.programs.player`, but a module of a unit writes only its own entry, `dotfiles.base.r`, the entries of the layers below its own, and, in a Program or base, the upstream options (docs/flake-modules.md 4.1 and 4.2)."
  ];
assert expect "two files of the base layer that write a value that does not merge"
  (reports "nixos" (
    kept
    // {
      "layers/base/a/nixos.nix" = {
        layers.base.a.nixos.zone = "zone";
      };
      "layers/base/b/nixos.nix" = {
        layers.base.b.nixos.zone = "zone";
      };
    }
  ))
  [
    "zone is written by base module 'nix/layers/base/a/nixos.nix' and base module 'nix/layers/base/b/nixos.nix'; a value that does not merge has one owner."
  ];
# docs/flake-modules.md 4.4: a module of an exception reaches the
# configuration without the rules, and is not a writer: it reads the Program,
# and writes, with a priority, a value that the body writes.
assert evaluates (seen "nixos" excepted);
assert expect "what an exception gives a NixOS system" (seen "nixos" excepted) [
  "false"
  "u common"
  "u nixos"
  "w nixos"
];
assert expect "an exception that writes a value that the body writes" (reports "nixos" excepted)
  [ ];
pkgs.runCommandLocal "meta-configuration-layers" { } ''touch "$out"''
