# The configurations that the mechanism makes of the Hosts
# (`nix/loader/assembly.nix`) with fake files: their names, the values that
# tell them apart, the modules that each one gets, the outputs of the flake
# that hold them, and what an error in a Host stops (nix/loader/default.nix 3
# and 4.3). It gives `true`.
#
# As in `default.nix`, `kept` holds fake files that keep the rules, and each
# case that breaks a rule replaces or adds files.
{
  lib,
  load,
  entriesOf,
  expect,
  evaluates,
}:
let
  # What every configuration declares.
  declarations.options.assertions = lib.mkOption { type = lib.types.listOf lib.types.raw; };
  # A fake of what an input makes of the modules of a configuration. It keeps
  # which function got them, and for which platform.
  evaluate =
    made: modules:
    (lib.evalModules { modules = [ declarations ] ++ modules; }).config // { inherit made; };
  inputs = {
    nixpkgs = {
      # The packages of a Home are the name of their platform.
      outPath = builtins.toFile "nixpkgs.nix" "{ system }: system";
      lib.nixosSystem = { system, modules }: evaluate "NixOS on ${system}" modules;
    };
    home-manager = {
      lib.homeManagerConfiguration = { pkgs, modules }: evaluate "a Home on ${pkgs}" modules;
      nixosModules.home-manager.options.home-manager.users = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submoduleWith { modules = [ declarations ]; });
      };
    };
    nix-darwin.lib.darwinSystem = { system, modules }: evaluate "nix-darwin on ${system}" modules;
  };

  # The flake side of `files`, on two platforms, where the deployment `ready`
  # of `linux` has a report.
  flake =
    files:
    (lib.evalModules {
      modules = [
        (load {
          inherit inputs;
          entries = entriesOf files;
          reports = [ "nix/layers/hosts/linux/deployments/ready/facter.json" ];
        })
        {
          options.systems = lib.mkOption { type = lib.types.listOf lib.types.str; };
          config.systems = [
            "aarch64-darwin"
            "x86_64-linux"
          ];
        }
      ];
    }).config;

  # The module of a Host or a base unit that says in the entry of the base unit
  # `b` that a configuration has it.
  says = place: { dotfiles.base.b.seen = [ place ]; };

  kept = {
    "library/shared.nix" = {
      library.shared.value = "library";
    };
    "layers/base/identity/values.nix" = {
      layers.base.identity.values.runtime = {
        defaults = {
          theme = "light";
          session = "gui";
        };
        themes = [
          "dark"
          "light"
        ];
        sessions = [
          "gui"
          "tty"
        ];
      };
    };
    "layers/base/identity/common.nix" = {
      layers.base.identity.common.options.dotfiles.base.identity = lib.mkOption {
        type = lib.types.raw;
      };
    };
    "layers/base/b/common.nix" = {
      layers.base.b.common = {
        options.dotfiles.base.b.seen = lib.mkOption { type = lib.types.listOf lib.types.str; };
        config = says "base common";
      };
    };
    "layers/base/b/nixos.nix" = {
      layers.base.b.nixos = says "base nixos";
    };
    # A Host with several accounts and deployments, which leaves the theme and
    # the session to the defaults.
    "layers/hosts/linux/interface.nix" = {
      layers.hosts.linux.interface = {
        system = "x86_64-linux";
        targets = [
          "home"
          "nixos"
        ];
        accounts = [
          "a"
          "b"
        ];
        primaryAccount = "b";
        deployments = [
          "pending"
          "ready"
        ];
      };
    };
    "layers/hosts/linux/common.nix" = {
      layers.hosts.linux.common = says "linux common";
    };
    "layers/hosts/linux/home.nix" = {
      layers.hosts.linux.home = says "linux home";
    };
    "layers/hosts/linux/nixos.nix" = {
      layers.hosts.linux.nixos = says "linux nixos";
    };
    # A Host with one account and one deployment, and several themes and
    # sessions.
    "layers/hosts/mac/interface.nix" = {
      layers.hosts.mac.interface = {
        system = "aarch64-darwin";
        targets = [
          "darwin"
          "home"
        ];
        accounts = [ "a" ];
        deployments = [ "native" ];
        runtime = {
          themes = [
            "dark"
            "light"
          ];
          sessions = [
            "gui"
            "tty"
          ];
        };
      };
    };
    "layers/hosts/mac/darwin.nix" = {
      layers.hosts.mac.darwin = says "mac darwin";
    };
  };
  passing = (flake kept).configurations;
  inherit (flake kept) outputs;
  # The names of the checks of the platform `system` that build a configuration.
  checks =
    system:
    lib.filter (lib.hasPrefix "build-") (
      lib.attrNames (
        outputs.checks {
          stdenv.hostPlatform = {
            inherit system;
            isLinux = lib.hasSuffix "-linux" system;
          };
        }
      )
    );
  system = passing.nixos.linux--deployment-ready;
  # What the configuration `configuration` has seen of the modules, in the order
  # of the alphabet.
  seen = configuration: lib.naturalSort configuration.dotfiles.base.b.seen;

  # `kept` with a Host that does not have the default session.
  withoutDefault = flake (
    kept
    // {
      "layers/hosts/mac/interface.nix" = lib.recursiveUpdate kept."layers/hosts/mac/interface.nix" {
        layers.hosts.mac.interface.runtime.sessions = [ "tty" ];
      };
    }
  );
  # The names of the configurations of each class of `configurations` that a
  # person means who names a Host and nothing else.
  defaults = lib.mapAttrs (
    _: configurations:
    lib.attrNames (lib.filterAttrs (_: one: lib.all lib.id (lib.attrValues one.default)) configurations)
  );

  # `kept` with a Host whose `interface` does not evaluate, one with a class
  # file that does not evaluate, and one with a class file that none of its
  # `targets` reads.
  brokenInterface = flake (
    kept // { "layers/hosts/mac/interface.nix" = throw "a file that does not evaluate"; }
  );
  brokenClass = flake (
    kept // { "layers/hosts/linux/nixos.nix" = throw "a file that does not evaluate"; }
  );
  unusedClass = flake (
    kept
    // {
      "layers/hosts/linux/darwin.nix" = {
        layers.hosts.linux.darwin = { };
      };
    }
  );
in
# 3: the mechanism makes the configurations of the Hosts: a Home for each
# account, theme and session, and a system for each deployment, theme and
# session. A theme and a session are in the names only where the Host has
# several.
assert expect "the names of the configurations" (lib.mapAttrs (_: lib.attrNames) passing) {
  home = [
    "linux--account-a"
    "linux--account-b"
    "mac--account-a--theme-dark--session-gui"
    "mac--account-a--theme-dark--session-tty"
    "mac--account-a--theme-light--session-gui"
    "mac--account-a--theme-light--session-tty"
  ];
  nixos = [
    "linux--deployment-pending"
    "linux--deployment-ready"
  ];
  darwin = [
    "mac--deployment-native--theme-dark--session-gui"
    "mac--deployment-native--theme-dark--session-tty"
    "mac--deployment-native--theme-light--session-gui"
    "mac--deployment-native--theme-light--session-tty"
  ];
};
# 3: the mechanism marks the configurations of the default account or
# deployment, theme and session of their Host. A Host with several deployments
# that names no default has none, and one without the default session of every
# Host takes its first.
assert expect "the default configurations" (defaults passing) {
  home = [
    "linux--account-b"
    "mac--account-a--theme-light--session-gui"
  ];
  nixos = [ ];
  darwin = [ "mac--deployment-native--theme-light--session-gui" ];
};
assert expect "the marks of a system" passing.nixos.linux--deployment-ready.default {
  deployment = false;
  theme = true;
  session = true;
};
assert expect "the default configurations without the default session"
  (defaults withoutDefault.configurations).darwin
  [ "mac--deployment-native--theme-light" ];
# 3: the mechanism writes the values that tell a configuration apart in the
# entry of `identity`. A Home that a system embeds has those of the Home of its
# account.
assert expect "the identity of a system" system.configuration.dotfiles.base.identity {
  name = "linux--deployment-ready";
  host = "linux";
  deployment = "ready";
  account = "b";
  targets = [
    "home"
    "nixos"
  ];
  runtime = {
    theme = "light";
    session = "gui";
  };
};
assert expect "the identity of a Home"
  passing.home.mac--account-a--theme-dark--session-tty.configuration.dotfiles.base.identity
  {
    name = "mac--account-a--theme-dark--session-tty";
    host = "mac";
    deployment = null;
    account = "a";
    targets = [
      "darwin"
      "home"
    ];
    runtime = {
      theme = "dark";
      session = "tty";
    };
  };
assert expect "the Homes in a system"
  (lib.mapAttrs (_: home: home.dotfiles.base.identity) system.configuration.home-manager.users)
  {
    a = passing.home.linux--account-a.identity;
    b = passing.home.linux--account-b.identity;
  };
# 3 and 4.5: a configuration has the modules of its class and those of
# `common`, of its own Host and of the units of the layers below, and is made
# by the input of its class, for the platform of its Host.
assert expect "the modules of a NixOS system" (seen system.configuration) [
  "base common"
  "base nixos"
  "linux common"
  "linux nixos"
];
assert expect "the modules of a Home in a system" (seen system.configuration.home-manager.users.a) [
  "base common"
  "linux common"
  "linux home"
];
assert expect "the modules of a Home" (seen passing.home.linux--account-a.configuration) [
  "base common"
  "linux common"
  "linux home"
];
assert expect "the modules of a nix-darwin system"
  (seen passing.darwin.mac--deployment-native--theme-dark--session-gui.configuration)
  [
    "base common"
    "mac darwin"
  ];
assert expect "what makes the configurations"
  (lib.mapAttrs (
    _: configurations: lib.unique (map (one: one.configuration.made) (lib.attrValues configurations))
  ) passing)
  {
    home = [
      "a Home on x86_64-linux"
      "a Home on aarch64-darwin"
    ];
    nixos = [ "NixOS on x86_64-linux" ];
    darwin = [ "nix-darwin on aarch64-darwin" ];
  };
# A NixOS system is ready when its deployment has a report. The other
# configurations need none.
assert expect "the configurations that are not ready"
  (lib.mapAttrs (
    _: configurations: lib.attrNames (lib.filterAttrs (_: one: !one.ready) configurations)
  ) passing)
  {
    home = [ ];
    nixos = [ "linux--deployment-pending" ];
    darwin = [ ];
  };
assert expect "where the report of a deployment goes" passing.nixos.linux--deployment-pending.report
  "nix/layers/hosts/linux/deployments/pending/facter.json";
# 3 and 4.1: the outputs of the flake hold the configurations that are ready,
# and a check for each one, on its platform, that builds it.
assert expect "the outputs of the configurations" (lib.mapAttrs (_: lib.attrNames) outputs.flake) {
  homeConfigurations = lib.attrNames passing.home;
  nixosConfigurations = [ "linux--deployment-ready" ];
  darwinConfigurations = lib.attrNames passing.darwin;
};
assert expect "the checks of the configurations on Linux" (checks "x86_64-linux") [
  "build-home-linux--account-a"
  "build-home-linux--account-b"
  "build-nixos-linux--deployment-ready"
];
assert expect "the checks of the configurations on another platform" (checks "aarch64-linux") [ ];
assert expect "the number of the checks of the configurations on Darwin" (lib.length (
  checks "aarch64-darwin"
)) 8;
# 4.3: an error in the `interface` of a Host stops the lists of the
# configurations, which it is part of, and nothing else. The names of the
# outputs do not come from the Hosts, so that the others still evaluate.
assert !evaluates (lib.attrNames brokenInterface.configurations.home);
assert expect "the outputs of the flake with an error in a Host"
  (lib.attrNames brokenInterface.outputs.flake)
  (lib.attrNames outputs.flake);
assert evaluates brokenInterface.layers.hosts.linux.interface;
assert evaluates (lib.length brokenInterface.layers.base.b.common);
assert evaluates brokenInterface.library.shared;
# 4.3: an error in a class file of a Host stops only the configurations that
# read the file.
assert expect "the systems of a Host with an error" (lib.attrNames brokenClass.configurations.nixos)
  [
    "linux--deployment-pending"
    "linux--deployment-ready"
  ];
assert !evaluates (seen brokenClass.configurations.nixos.linux--deployment-ready.configuration);
assert evaluates (seen brokenClass.configurations.home.linux--account-a.configuration);
# 4.1: a class file of a Host that none of its `targets` reads stops the
# configurations of the Host, and is not dropped without a word.
assert !evaluates (seen unusedClass.configurations.home.linux--account-a.configuration);
assert evaluates (
  seen unusedClass.configurations.home.mac--account-a--theme-dark--session-gui.configuration
);
true
