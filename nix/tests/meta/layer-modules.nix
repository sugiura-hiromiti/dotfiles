# The rules of the Feature, Program and base layers (`nix/lib/layer-module.nix`).
# Fake modules are wrapped and evaluated with Features and Programs from the
# constructors, and with fake upstream options.
{ lib, pkgs }:
let
  inherit (import ../../lib/constructors.nix { inherit lib; })
    implementFeature
    mkFeature
    mkProgram
    ;
  layersWith =
    upstreamAllowlist: import ../../lib/layer-module.nix { inherit lib upstreamAllowlist; };
  layers = layersWith [ ];

  declarations = {
    options = {
      assertions = lib.mkOption { type = lib.types.listOf lib.types.raw; };
      # An upstream option that a Feature may write, and one that it may not.
      home = {
        packages = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
        };
        shell = lib.mkOption {
          type = lib.types.str;
          default = "upstream";
        };
      };
    };
    config._module.args = {
      fixture = "from a module argument";
      osConfig.home.shell = "from the system";
    };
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
  program =
    name:
    { config, ... }:
    mkProgram {
      inherit config name;
      description = "a fake Program";
      options.volume = lib.mkOption {
        type = lib.types.int;
        default = 1;
      };
    };
  evaluate =
    modules:
    lib.evalModules {
      modules = [
        declarations
        media
        game
        (program "player")
        (program "viewer")
      ]
      ++ modules;
    };

  # A wrapped module without a file of its own gets its location from here.
  location = "/fake/module.nix";
  locate = lib.setDefaultModuleLocation location;
  feature = {
    name = "Feature";
    wrap = module: layers.feature (locate module);
  };
  player = {
    name = "Program";
    wrap = module: layers.program "player" (locate module);
  };
  base = {
    name = "base";
    wrap = module: layers.base (locate module);
  };

  expect =
    name: actual: expected:
    lib.assertMsg (
      actual == expected
    ) "meta-layer-modules: ${name}: got ${builtins.toJSON actual}, not ${builtins.toJSON expected}";
  reports =
    evaluated:
    map (entry: entry.message) (lib.filter (entry: !entry.assertion) evaluated.config.assertions);
  # The module has no report, and its definitions arrive.
  passes =
    layer: name: module: get: expected:
    let
      evaluated = evaluate [ (layer.wrap module) ];
    in
    expect "${name} is not reported" (reports evaluated) [ ]
    && expect "${name} keeps its definitions" (get evaluated.config) expected;
  stops =
    layer: name: module: violations:
    expect "${name} is reported" (reports (evaluate [ (layer.wrap module) ])) (
      map (violation: "${layer.name} module '${location}': ${violation}.") violations
    );
  # A module that uses what `read` gets from its arguments does not evaluate,
  # and does without the wrapping.
  readStops =
    layer: name: read:
    let
      module =
        { config, osConfig, ... }:
        {
          home.packages = [
            (toString (read {
              inherit config osConfig;
            }))
          ];
        };
      evaluates =
        module:
        (builtins.tryEval (builtins.deepSeq (evaluate [ module ]).config.home.packages true)).success;
    in
    expect "${name} stops the evaluation" (evaluates (layer.wrap module)) false
    && expect "${name} evaluates without the wrapping" (evaluates module) true;

  packages = config: config.home.packages;
  # A module with a key of its own.
  keyed = {
    key = "keyed";
    home.packages = [ "keyed" ];
  };
  # Modules in files.
  file = builtins.toFile "feature.nix" ''{ home.packages = [ "from a file" ]; }'';
  upstreamFile = builtins.toFile "upstream.nix" ''
    { config, ... }:
    {
      home.packages = [ config.home.shell ];
      home.shell = "from a Feature";
    }
  '';

  enableWritten = option: "${option} is written; add a reason to requestedBy instead";
  otherPriority = option: "${option} is written at another priority";
  upstreamWritten = option: "${option} is written; move it to a Program or to base";
  foreignWritten = option: "${option} is written; only Hosts and Features write it";
  playerEnable = enableWritten "dotfiles.programs.player.enable";
in
# The module system sees the same module.
assert passes feature "a function of module arguments" (
  { fixture, ... }:
  {
    home.packages = [ fixture ];
  }
) packages [ "from a module argument" ];
assert passes feature "a top-level mkIf" (lib.mkIf true {
  home.packages = [ "conditional" ];
}) packages [ "conditional" ];
assert passes feature "a top-level mkIf from a function" (
  { lib, ... }: lib.mkIf true { home.packages = [ "conditional" ]; }
) packages [ "conditional" ];
assert expect "a module without a file gets the location of its importer"
  (evaluate [ (feature.wrap { home.packages = [ "inline" ]; }) ]).options.home.packages.files
  [ location ];
assert expect "a file is the location of its definitions"
  (evaluate [ (feature.wrap file) ]).options.home.packages.files
  [ file ];
assert expect "a file that is imported with and without the wrapping is loaded once"
  (evaluate [
    (layers.feature file)
    (feature.wrap file)
    file
  ]).config.home.packages
  [ "from a file" ];
assert expect "a module keeps its own key"
  (evaluate [
    (feature.wrap keyed)
    (feature.wrap keyed)
  ]).config.home.packages
  [ "keyed" ];

# A Feature writes requests, not `enable`.
assert passes feature "a request" {
  dotfiles.programs.player.requestedBy.media = "plays films";
} (config: config.dotfiles.programs.player.enable) true;
assert passes feature "an option named enable inside a Feature" {
  dotfiles.features.media.films.enable = true;
} (config: config.dotfiles.features.media.films.enable) true;
assert stops feature "the enable of a Program" {
  dotfiles.programs.player.enable = lib.mkDefault true;
} [ playerEnable ];
assert stops feature "the enable of another Feature" {
  dotfiles.features.game.enable = true;
} [ (enableWritten "dotfiles.features.game.enable") ];
assert stops feature "an implementation that is not active" (
  { config, ... }:
  implementFeature {
    inherit config;
    name = "media";
    implementation.dotfiles.programs.player.enable = true;
  }
) [ playerEnable ];
assert stops feature "a definition under a false condition" (lib.mkIf false {
  dotfiles.programs.player.enable = true;
}) [ playerEnable ];
assert stops feature "a definition in a later mkMerge item" {
  dotfiles = lib.mkMerge [
    { programs.player.requestedBy.media = "plays films"; }
    { programs.player.enable = true; }
  ];
} [ playerEnable ];
assert stops feature "a definition in an imported module" {
  imports = [ { dotfiles.programs.player.enable = true; } ];
} [ playerEnable ];

# A Feature writes requests at the normal priority.
assert stops feature "mkForce on the table" {
  dotfiles.programs.player.requestedBy = lib.mkForce { media = "plays films"; };
} [ (otherPriority "dotfiles.programs.player.requestedBy") ];
assert stops feature "mkForce that empties the table" {
  dotfiles.features.game.requestedBy = lib.mkForce { };
} [ (otherPriority "dotfiles.features.game.requestedBy") ];
assert stops feature "mkDefault on one request" {
  dotfiles.programs.player.requestedBy.media = lib.mkDefault "plays films";
} [ (otherPriority "dotfiles.programs.player.requestedBy.media") ];
assert stops feature "mkDefault on one request inside mkBefore" {
  dotfiles.programs.player.requestedBy = lib.mkBefore { media = lib.mkDefault "plays films"; };
} [ (otherPriority "dotfiles.programs.player.requestedBy.media") ];
assert stops feature "mkForce on every Program" {
  dotfiles.programs = lib.mkForce { player.requestedBy.media = "plays films"; };
} [ (otherPriority "dotfiles.programs.player.requestedBy") ];

# Outside `dotfiles`, a Feature writes lists of packages and reports, and reads
# nothing.
assert passes feature "packages and a report" {
  assertions = [
    {
      assertion = true;
      message = "holds";
    }
  ];
  home.packages = lib.mkForce [ "forced" ];
} packages [ "forced" ];
assert passes feature "the options of another Feature and of a Program"
  (
    { config, ... }:
    {
      home.packages = [
        (lib.boolToString config.dotfiles.features.game.enable)
        (toString config.dotfiles.programs.player.volume)
      ];
    }
  )
  packages
  [
    "false"
    "1"
  ];
assert stops feature "an upstream option" { home.shell = "from a Feature"; } [
  (upstreamWritten "home.shell")
];
assert stops feature "an upstream option under a false condition" {
  home = lib.mkMerge [
    { packages = [ "allowed" ]; }
    (lib.mkIf false { shell = "from a Feature"; })
  ];
} [ (upstreamWritten "home.shell") ];
assert readStops feature "a Feature that reads an upstream option" (
  { config, ... }: config.home.shell
);
assert readStops feature "a Feature that reads the system's configuration" (
  { osConfig, ... }: osConfig.home.shell
);

# The allowlist lifts the rules on upstream options from a Feature file that
# still needs it.
assert expect "a listed file uses upstream options"
  (
    let
      evaluated = evaluate [ ((layersWith [ upstreamFile ]).feature upstreamFile) ];
    in
    {
      reports = reports evaluated;
      packages = evaluated.config.home.packages;
    }
  )
  {
    reports = [ ];
    packages = [ "from a Feature" ];
  };
assert expect "a listed file without upstream options is reported" (reports (evaluate [
  ((layersWith [ file ]).feature file)
])) [ "Feature module '${file}': it writes no upstream option; remove it from the allowlist." ];
assert expect "a listed file that does not exist stops the evaluation"
  (builtins.tryEval (
    builtins.deepSeq
      (evaluate [
        ((layersWith [ "/nonexistent/feature.nix" ]).feature file)
      ]).config.assertions
      true
  )).success
  false;

# A Program uses upstream options and its own entry.
assert passes player "its own entry and an upstream option"
  (
    { config, ... }:
    {
      dotfiles.programs.player.volume = 2;
      home.packages = [
        config.home.shell
        (toString config.dotfiles.programs.player.volume)
      ];
      home.shell = "from a Program";
    }
  )
  packages
  [
    "from a Program"
    "2"
  ];
assert expect "a Program evaluates without Features" (reports (
  lib.evalModules {
    modules = [
      declarations
      (layers.program "player" (program "player"))
    ];
  }
)) [ ];
assert stops player "another Program" { dotfiles.programs.viewer.volume = 2; } [
  (foreignWritten "dotfiles.programs.viewer")
];
assert stops player "a Feature" { dotfiles.features.media.films.enable = true; } [
  (foreignWritten "dotfiles.features.media")
];
assert stops player "a declaration in a Feature" {
  imports = [
    { options.dotfiles.features.media.player = lib.mkEnableOption "a choice from a Program"; }
  ];
} [ "dotfiles.features.media is declared" ];
assert readStops player "a Program that reads another Program" (
  { config, ... }: config.dotfiles.programs.viewer.volume
);
assert readStops player "a Program that reads a Feature" (
  { config, ... }: lib.boolToString config.dotfiles.features.media.enable
);

# A base module uses upstream options.
assert passes base "an upstream option" (
  { config, ... }:
  {
    home.packages = [ config.home.shell ];
    home.shell = "from base";
  }
) packages [ "from base" ];
assert stops base "a Program" { dotfiles.programs.player.volume = 2; } [
  (foreignWritten "dotfiles.programs.player")
];
assert readStops base "a base module that reads a Program" (
  { config, ... }: config.dotfiles.programs.player.volume
);
assert readStops base "a base module that reads a Feature" (
  { config, ... }: lib.boolToString config.dotfiles.features.media.enable
);
pkgs.runCommandLocal "meta-layer-modules" { } ''touch "$out"''
