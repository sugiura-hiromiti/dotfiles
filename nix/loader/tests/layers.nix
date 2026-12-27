# The layers on the flake side (`nix/loader/layers.nix`) with fake files: what
# a unit file writes, what it gets and reads, what a module of a unit gets,
# declares, writes and reads in a configuration
# (`nix/loader/configuration.nix`), and what stops an evaluation
# (nix/loader/default.nix 3, 4.1, 4.2 and 4.3). It gives `true`.
#
# As in `default.nix`, `kept` holds fake files that keep the rules, and each
# case that breaks a rule replaces or adds files.
{
  lib,
  flakeWith,
  expect,
  evaluates,
  definitions,
}:
let
  # Fake inputs: `self`, and one that a file names. It has an upstream module,
  # which declares an option and gives an argument.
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
    # A unit of the bottom layer, which the units above it read.
    "layers/base/b/values.nix" = {
      layers.base.b.values.value = "base";
    };
    # An option in one file, and one in the files of its directory.
    "layers/programs/p/home.nix" = {
      layers.programs.p.home.seen = [ "home" ];
    };
    "layers/programs/p/nixos/first.nix" = {
      layers.programs.p.nixos.seen = [ "first" ];
    };
    "layers/programs/p/nixos/second.nix" = {
      layers.programs.p.nixos.seen = [ "second" ];
    };
    # A module in a configuration: it declares an option in the entry of its
    # unit, and imports an upstream module, which declares its own. It writes
    # its own entry, an entry of a layer below, and, as a Program, an upstream
    # option. It takes the argument that the upstream module gives.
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
    # What a file gets, and what it reads of the flake side.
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
    # A unit beside `p`, and one in the layer above it, that read it.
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
  # Whether `kept`, with `files` added or in place of its own, stops reading
  # `layers` at `path`, such as `"programs.p.home"`. The path is one that
  # `kept` has, so that a misspelt one does not pass.
  stops =
    files: path:
    let
      at = lib.splitString "." path;
    in
    lib.hasAttrByPath at passing.layers
    && !evaluates (lib.getAttrFromPath at (flake (kept // files)).layers);
  # The configuration that the class at `path`, such as `"programs.p.common"`,
  # makes of `kept` with `files` added or in place of its own. It declares
  # `assertions`, as a configuration does, and ignores what the modules write
  # to options that nothing declares.
  configure =
    files: path:
    lib.evalModules {
      modules = lib.getAttrFromPath (lib.splitString "." path) (flake (kept // files)).layers ++ [
        {
          options.assertions = lib.mkOption {
            type = lib.types.listOf lib.types.raw;
            default = [ ];
          };
          config._module.check = false;
        }
      ];
    };
  # What `read` gives for the arguments of the module of the class `common` of
  # the unit `name` of `layer`, in a configuration with the upstream module and
  # with an option in an entry of a layer above, of its own layer and of a
  # layer below, and in a part of `dotfiles` that is no layer. The value of
  # each is its place. The configuration gives `osConfig`, as a system gives it
  # to a Home that it embeds. The module writes what it reads in an entry of
  # base, which a unit of every layer writes.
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
            };
          }
        ];
    }).config.dotfiles.base.b.read;
  # The messages of the assertions that fail in `configuration`.
  failed =
    configuration:
    map (assertion: assertion.message) (
      lib.filter (assertion: !assertion.assertion) configuration.config.assertions
    );
  # Whether `module`, as the module of the class `common` of the unit `name` of
  # `layer`, stops the configuration.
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
  # `kept` with a `.nix` file in `p` that names no option, which the mechanism
  # does not read, and a unit `s` of only such a file.
  strayed = flake (
    kept
    // {
      "layers/programs/p/hom.nix" = import (builtins.toFile "unparsed.nix" "{ layers = ");
      "layers/programs/s/hom.nix" = { };
    }
  );
  # The tool `t` of `kept` with its files `files`, by their paths below it, and
  # with `values` where they have none.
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
  # `kept` with an input that has the name of an argument.
  hiding = flakeWith (inputs // { lib = { }; }) kept;
  # `kept` with a class file that does not parse, and a `values` file that does
  # not evaluate beside a class file.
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
# 4.1: a file writes the option that its path names. A class holds one module
# for each file, located at it.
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
# 4.1: a file writes nothing else.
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
# 4.1: a `.nix` file of a unit that names none of its options stops the unit,
# which is still listed, and what reads it. A file that the mechanism does not
# read would be dropped without a word.
assert !evaluates strayed.layers.programs.p.home;
assert !evaluates strayed.layers.programs.s;
assert expect "a unit of a stray file is listed" (lib.attrNames strayed.layers.programs) [
  "p"
  "q"
  "s"
];
assert !evaluates strayed.layers.programs.q.values;
assert evaluates strayed.layers.base.b.values;
assert stops { "layers/programs/p/data/a.nix" = { }; } "programs.p.values";
# 4.1: a tool gives a configuration no module: it makes outputs of the
# configurations.
assert evaluates (tool { }).values;
assert
  !evaluates
    (tool {
      "common.nix" = {
        layers.tools.t.common = { };
      };
    }).values;
# 4.1: a file of the outputs of a tool, or of the tests of a unit, writes the
# item that it is named after.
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
# 4.1: a `.nix` file outside every unit stops every layer, but neither the
# library, which no unit is, nor the tools, which repair the others (4.3).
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
    "layers/stray.nix"
    "layers/programs/stray.nix"
    "layers/unknown/u/home.nix"
  ]
) [ ];
# 4.1: in a configuration, a module of a unit declares options only in the
# entry of its unit, `dotfiles.<layer>.<name>`: not upstream, not in another
# entry, not above its own, in each form of a module (an attribute set, a
# function, a path). A module that it imports, such as an upstream module,
# declares its own.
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
# 4.1: a Host declares no option: it has no entry.
assert stopsConfiguration "hosts" "h" { options.dotfiles.hosts.h.given = lib.mkOption { }; };
# 4.2: a Host and a Feature neither import a module nor disable one, which
# would lead around the entries of the Programs and base.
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
# 4.1 and 4.2: in a configuration, a module of a unit writes its own entry,
# the entries of the layers below its own, and, in a Program or base, the
# upstream options. A write elsewhere is a failed assertion that names the
# file and what it writes: an entry of its own layer or of a layer above, a
# part of `dotfiles` that is no layer, `_module`, the module system's own, and,
# in a Host or a Feature, an upstream option, `meta` beside `config` too. The
# conditions around a write are not evaluated.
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
# 4.2: in a configuration, a module of a unit reads the entries of its own
# layer and the layers below, and, in a Program or base, the upstream options.
# Reading an entry of a layer above, a part of `dotfiles` that is no layer,
# `_module`, or, in a Host or a Feature, an upstream option stops the
# configuration.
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
# 4.3: `options` shows the types of the options in the same places, and not
# their values, which would lead around the rule on `config`.
assert expect "what a module reads of an option" (reads "programs" "p" (
  { options, ... }: options.dotfiles.programs.q.given.type.name
)) "str";
assert
  !evaluates (reads "programs" "p" ({ options, ... }: options.dotfiles.programs.q.given.value));
assert !evaluates (reads "features" "f" ({ options, ... }: options.upstream.type.name));
# 4.3: a module of a unit gets only the arguments that it names: `config`,
# `lib`, `options` and `pkgs`, and, in a unit that takes an input, what the
# modules of the input give. The system around a Home, `osConfig`, is none of
# them, even with a default.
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
# 4.2 and 4.3: a file gets `lib`, `config` and the inputs that it names. It
# reads the library and the units of its own layer and the layers below.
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
# 4.2: a unit reads all of its own on the flake side, but of another unit only
# the values and the modules.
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
# 4.2: a unit does not read the layers above its own, even one without units.
assert stops {
  "layers/programs/p/values.nix" =
    { config, ... }:
    {
      layers.programs.p.values.above = config.layers.features;
    };
} "programs.p.values";
# 4.3: a file gets only the arguments that it names, out of `lib`, `config`
# and the inputs but `self`, even with a default.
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
# 4.3: a tool also gets the source of the repository and the outputs of the
# flake, and reads the configurations, which it makes outputs of. No unit of
# another layer does (`config` above).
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
# 4.3: an input with the name of an argument would hide it. It stops the
# units, but not the library.
assert !evaluates hiding.layers.programs.p.values;
assert evaluates hiding.library.shared;
# 4.3: a file that does not evaluate stops only what reads it. The modules of
# a class are counted without reading their files.
assert expect "a class file that does not parse is counted"
  (lib.length broken.layers.programs.p.home)
  1;
assert evaluates broken.layers.programs.p.nixos;
assert evaluates broken.layers.programs.p.values;
assert evaluates broken.layers.programs.q.home;
assert !evaluates broken.layers.programs.q.values;
assert evaluates broken.layers.base.b.values;
true
