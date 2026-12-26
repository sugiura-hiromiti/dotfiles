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
          inputs = { };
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
    };
  };
  # The configuration of `target` with the modules that `files` give it.
  evaluate =
    target: files:
    lib.evalModules {
      modules = [ declarations ] ++ layerModules (flake files).layers target;
    };
  seen = target: files: lib.sort lib.lessThan (evaluate target files).config.seen;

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
pkgs.runCommandLocal "meta-configuration-layers" { } ''touch "$out"''
