# The restriction on Feature modules (`nix/lib/feature-module.nix`): a Feature
# module does not write `enable`, and does not change the priority of
# `requestedBy`. Fake Feature modules are wrapped and evaluated with Features
# and a Program from the constructors.
{ lib, pkgs }:
let
  inherit (import ../../lib/constructors.nix { inherit lib; })
    implementFeature
    mkFeature
    mkProgram
    ;
  featureModule = import ../../lib/feature-module.nix { inherit lib; };

  declarations = {
    options = {
      assertions = lib.mkOption { type = lib.types.listOf lib.types.raw; };
      # An option outside `dotfiles`.
      effects = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
      };
    };
    config._module.args.fixture = "from a module argument";
  };
  media = mkFeature {
    name = "media";
    description = "the fake Feature that the wrapped modules implement";
    options.films.enable = lib.mkEnableOption "a choice inside the fake Feature";
  };
  game = mkFeature {
    name = "game";
    description = "another fake Feature";
  };
  player =
    { config, ... }:
    mkProgram {
      inherit config;
      name = "player";
      description = "a fake Program";
    };
  evaluate =
    modules:
    lib.evalModules {
      modules = [
        declarations
        media
        game
        player
      ]
      ++ modules;
    };

  # A wrapped module without a file of its own gets its location from here.
  location = "/fake/features/media.nix";
  wrap = module: featureModule (lib.setDefaultModuleLocation location module);
  # A module with a key of its own.
  keyed = {
    key = "keyed";
    effects = [ "keyed" ];
  };
  # A module in a file.
  file = builtins.toFile "feature.nix" ''{ effects = [ "from a file" ]; }'';

  expect =
    name: actual: expected:
    lib.assertMsg (
      actual == expected
    ) "meta-feature-modules: ${name}: got ${builtins.toJSON actual}, not ${builtins.toJSON expected}";
  reports =
    evaluated:
    map (entry: entry.message) (lib.filter (entry: !entry.assertion) evaluated.config.assertions);
  # The module has no report, and its definitions arrive.
  passes =
    name: module: get: expected:
    let
      evaluated = evaluate [ (wrap module) ];
    in
    expect "${name} is not reported" (reports evaluated) [ ]
    && expect "${name} keeps its definitions" (get evaluated.config) expected;
  stops =
    name: module: violations:
    expect "${name} is reported" (reports (evaluate [ (wrap module) ])) (
      map (violation: "Feature module '${location}': ${violation}.") violations
    );
  enableWritten = option: "${option} is written; add a reason to requestedBy instead";
  otherPriority = option: "${option} is written at another priority";
  playerEnable = enableWritten "dotfiles.programs.player.enable";
in
# Allowed definitions.
assert passes "a request" {
  dotfiles.programs.player.requestedBy.media = "plays films";
} (config: config.dotfiles.programs.player.enable) true;
assert passes "an option named enable inside a Feature" {
  dotfiles.features.media.films.enable = true;
} (config: config.dotfiles.features.media.films.enable) true;
assert passes "mkForce outside dotfiles" {
  effects = lib.mkForce [ "forced" ];
} (config: config.effects) [ "forced" ];

# The module system sees the same module.
assert passes "a function of module arguments" (
  { fixture, ... }:
  {
    effects = [ fixture ];
  }
) (config: config.effects) [ "from a module argument" ];
assert passes "a top-level mkIf" (lib.mkIf true { effects = [ "conditional" ]; }) (
  config: config.effects
) [ "conditional" ];
assert passes "a top-level mkIf from a function" (
  { lib, ... }: lib.mkIf true { effects = [ "conditional" ]; }
) (config: config.effects) [ "conditional" ];
assert expect "a module without a file gets the location of its importer"
  (evaluate [ (wrap { effects = [ "inline" ]; }) ]).options.effects.files
  [ location ];
assert expect "a file is the location of its definitions"
  (evaluate [ (wrap file) ]).options.effects.files
  [ file ];
assert expect "a file that is imported with and without the wrapping is loaded once"
  (evaluate [
    (featureModule file)
    (wrap file)
    file
  ]).config.effects
  [ "from a file" ];
assert expect "a module keeps its own key"
  (evaluate [
    (wrap keyed)
    (wrap keyed)
  ]).config.effects
  [ "keyed" ];

# Writes of `enable`.
assert stops "the enable of a Program" {
  dotfiles.programs.player.enable = lib.mkDefault true;
} [ playerEnable ];
assert stops "the enable of another Feature" {
  dotfiles.features.game.enable = true;
} [ (enableWritten "dotfiles.features.game.enable") ];
assert stops "an implementation that is not active" (
  { config, ... }:
  implementFeature {
    inherit config;
    name = "media";
    implementation.dotfiles.programs.player.enable = true;
  }
) [ playerEnable ];
assert stops "a definition under a false condition" (lib.mkIf false {
  dotfiles.programs.player.enable = true;
}) [ playerEnable ];
assert stops "a definition in a later mkMerge item" {
  dotfiles = lib.mkMerge [
    { programs.player.requestedBy.media = "plays films"; }
    { programs.player.enable = true; }
  ];
} [ playerEnable ];
assert stops "a definition in an imported module" {
  imports = [ { dotfiles.programs.player.enable = true; } ];
} [ playerEnable ];

# Requests at another priority.
assert stops "mkForce on the table" {
  dotfiles.programs.player.requestedBy = lib.mkForce { media = "plays films"; };
} [ (otherPriority "dotfiles.programs.player.requestedBy") ];
assert stops "mkForce that empties the table" {
  dotfiles.features.game.requestedBy = lib.mkForce { };
} [ (otherPriority "dotfiles.features.game.requestedBy") ];
assert stops "mkDefault on one request" {
  dotfiles.programs.player.requestedBy.media = lib.mkDefault "plays films";
} [ (otherPriority "dotfiles.programs.player.requestedBy.media") ];
assert stops "mkDefault on one request inside mkBefore" {
  dotfiles.programs.player.requestedBy = lib.mkBefore { media = lib.mkDefault "plays films"; };
} [ (otherPriority "dotfiles.programs.player.requestedBy.media") ];
assert stops "mkForce on every Program" {
  dotfiles.programs = lib.mkForce { player.requestedBy.media = "plays films"; };
} [ (otherPriority "dotfiles.programs.player.requestedBy") ];
pkgs.runCommandLocal "meta-feature-modules" { } ''touch "$out"''
