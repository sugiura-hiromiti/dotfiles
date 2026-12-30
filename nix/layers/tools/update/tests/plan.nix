# `update` の plan（`values/plan.nix`）を、仕組みが持つ形
# （`nix/loader/assembly.nix`）の、偽の構成から作る。
{ lib, config }:
let
  # Host `host` の構成 1 つと、その名前。`rest` で変えない限り、評価できて、
  # どの値も Host の既定になる。`part` は、account か deployment。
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
  # 名前の順に並べたとき、Host の既定の account・deployment・session は、
  # 最初でも最後でもない。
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
  # script が target について読むもの。command は除く。
  target = lib.getAttrs [
    "name"
    "eval"
    "ready"
  ];
  expect =
    what: got: expected:
    lib.assertMsg (
      got == expected
    ) "${what}: ${builtins.toJSON got} になった。正しくは ${builtins.toJSON expected}。";
in
{
  layers.tools.update.tests.plan =
    # platform の Host を、それぞれの名前と、それぞれの primary account で
    # 引く。
    assert expect "Host の名前" here.aliases {
      account-only = "account-only";
      machine = "machine";
      on-the-network = "machine";
    };
    assert expect "account ごとの Host" here.defaultHosts {
      primary = "machine";
      user = "account-only";
    };
    assert expect "ほかの platform の Host" (lib.attrNames elsewhere.hosts) [ "mac" ];
    assert expect "ほかの Host と同じ名前を持つ Host"
      (builtins.tryEval (plan "here" { account-only = "machine"; }).aliases).success
      false;
    # 何も名指されないときに、script が選ぶもの。
    assert expect "Host の既定"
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
    assert expect "system がなく、session が 1 つの Host の既定" (removeAttrs here.hosts.account-only [ "home" ])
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
    assert expect "既定の deployment がない Host" elsewhere.hosts.mac.defaultDeployment null;
    # 構成を、それを見分ける値で引く。
    assert expect "Home の構成" (target here.hosts.machine.home.primary.dark.tty) {
      name = "machine--primary--tty";
      eval = "homeConfigurations.machine--primary--tty.drv.drvPath";
      ready = true;
    };
    assert expect "まだ評価できない NixOS の system" (target here.hosts.machine.system.targets.pending.dark.gui)
      {
        name = "machine--pending--gui";
        eval = "nixosConfigurations.machine--pending--gui.drv.drvPath";
        ready = false;
      };
    assert expect "Host の system の class"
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
