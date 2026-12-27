# The plan of `update` (`values/plan.nix`), from fake configurations in the
# list of the mechanism (`nix/loader/assembly.nix`).
{ lib, config }:
let
  # A configuration of the Host `host`, by its name: one that is ready and the
  # default one, but for what `rest` says. `part` is its account or its
  # deployment.
  one =
    class: system: host: part: session: rest:
    let
      home = class == "home";
      name = "${host}--${part}--${session}";
    in
    lib.nameValuePair name (
      lib.recursiveUpdate {
        inherit system;
        identity = {
          inherit name host;
          account = if home then part else "primary";
          deployment = if home then null else part;
          runtime = {
            inherit session;
            theme = "dark";
          };
        };
        ready = true;
        attrPath = [
          "${class}Configurations"
          name
          "drv"
        ];
        default = {
          ${if home then "account" else "deployment"} = true;
          theme = true;
          session = true;
        };
      } rest
    );
  # By name, the default account, deployment and session of a Host are neither
  # the first nor the last one.
  configurations = lib.mapAttrs (_: lib.listToAttrs) {
    home = [
      (one "home" "here" "machine" "other" "gui" {
        default = {
          account = false;
          session = false;
        };
      })
      (one "home" "here" "machine" "primary" "gui" { default.session = false; })
      (one "home" "here" "machine" "primary" "tty" { })
      (one "home" "here" "account-only" "guest" "tty" { default.account = false; })
      (one "home" "here" "account-only" "user" "tty" { })
      (one "home" "here" "account-only" "visitor" "tty" { default.account = false; })
      (one "home" "elsewhere" "mac" "primary" "gui" { })
    ];
    nixos = [
      (one "nixos" "here" "machine" "installed" "gui" { default.session = false; })
      (one "nixos" "here" "machine" "installed" "tty" { })
    ]
    ++
      map
        (
          deployment:
          one "nixos" "here" "machine" deployment "gui" {
            ready = false;
            default = {
              deployment = false;
              session = false;
            };
          }
        )
        [
          "absent"
          "pending"
        ];
    darwin =
      map (deployment: one "darwin" "elsewhere" "mac" deployment "gui" { default.deployment = false; })
        [
          "a"
          "b"
        ];
  };
  plan =
    system: networkNames:
    config.layers.tools.update.values.plan {
      inherit system configurations;
      networkNames = {
        account-only = "account-only";
        machine = "on-the-network";
        mac = "mac";
      }
      // networkNames;
    };
  here = plan "here" { };
  elsewhere = plan "elsewhere" { };
  # What the script reads of a target, but for the commands.
  target = lib.getAttrs [
    "name"
    "eval"
    "ready"
  ];
  expect =
    what: got: expected:
    lib.assertMsg (
      got == expected
    ) "${what}: got ${builtins.toJSON got}, expected ${builtins.toJSON expected}";
in
{
  layers.tools.update.tests.plan =
    # The Hosts of the platform, by each of their names and by the account that
    # is the primary one of each.
    assert expect "the names of the Hosts" here.aliases {
      account-only = "account-only";
      machine = "machine";
      on-the-network = "machine";
    };
    assert expect "the Host of each account" here.defaultHosts {
      primary = "machine";
      user = "account-only";
    };
    assert expect "the Hosts of the other platform" (lib.attrNames elsewhere.hosts) [ "mac" ];
    assert expect "a Host with a name of another one"
      (builtins.tryEval (plan "here" { account-only = "machine"; }).aliases).success
      false;
    # What the script chooses when the person names nothing.
    assert expect "the defaults of a Host"
      (removeAttrs here.hosts.machine [
        "home"
        "system"
      ])
      {
        autoSession = {
          gui = "gui";
          tty = "tty";
        };
        defaultDeployment = "installed";
        defaultSession = "tty";
        deployments = [
          "absent"
          "installed"
          "pending"
        ];
      };
    assert expect "the defaults of a Host with no system and one session"
      (removeAttrs here.hosts.account-only [ "home" ])
      {
        autoSession = {
          gui = "tty";
          tty = "tty";
        };
        defaultDeployment = null;
        defaultSession = "tty";
        deployments = [ ];
        system = null;
      };
    assert expect "the default deployment of a Host that names none"
      elsewhere.hosts.mac.defaultDeployment
      null;
    # The configurations, by what tells them apart.
    assert expect "a Home" (target here.hosts.machine.home.primary.dark.tty) {
      name = "machine--primary--tty";
      eval = "homeConfigurations.machine--primary--tty.drv.drvPath";
      ready = true;
    };
    assert expect "a NixOS system that is not ready"
      (target here.hosts.machine.system.targets.pending.dark.gui)
      {
        name = "machine--pending--gui";
        eval = "nixosConfigurations.machine--pending--gui.drv.drvPath";
        ready = false;
      };
    assert expect "the systems of the Hosts"
      (map (host: host.system.kind) [
        here.hosts.machine
        elsewhere.hosts.mac
      ])
      [
        "nixos"
        "darwin"
      ];
    pkgs: pkgs.runCommandLocal "update-plan" { } ''touch "$out"'';
}
