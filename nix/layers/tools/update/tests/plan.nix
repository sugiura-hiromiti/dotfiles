# `update` の plan（`values/plan.nix`）を、仕組みが持つ形
# （`nix/loader/assembly.nix`）の、偽の構成から作る。
{ lib, config }:
let
  # Host `host` の構成 1 つと、その名前。`rest` で変えない限り、評価できて、
  # どの値も Host の既定になる。`part` は、account か deployment。
  one =
    class: system: host: part: rest:
    let
      home = class == "home";
      name = "${host}--${part}";
    in
    lib.nameValuePair name (
      lib.recursiveUpdate {
        inherit system;
        identity = {
          inherit name host;
          account = if home then part else "primary";
          deployment = if home then null else part;
          runtime.theme = "dark";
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
        };
      } rest
    );
  # 名前の順に並べたとき、Host の既定の account と deployment は、最初でも
  # 最後でもない。
  configurations = lib.mapAttrs (_: lib.listToAttrs) {
    home = [
      (one "home" "here" "machine" "other" { default.account = false; })
      (one "home" "here" "machine" "primary" { })
      (one "home" "here" "machine" "visitor" { default.account = false; })
      (one "home" "here" "account-only" "guest" { default.account = false; })
      (one "home" "here" "account-only" "user" { })
      (one "home" "here" "account-only" "visitor" { default.account = false; })
      (one "home" "elsewhere" "mac" "primary" { })
    ];
    nixos = [
      (one "nixos" "here" "machine" "installed" { })
    ]
    ++
      map
        (
          deployment:
          one "nixos" "here" "machine" deployment {
            ready = false;
            default.deployment = false;
          }
        )
        [
          "absent"
          "pending"
        ];
    darwin =
      map (deployment: one "darwin" "elsewhere" "mac" deployment { default.deployment = false; })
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
        defaultDeployment = "installed";
        deployments = [
          "absent"
          "installed"
          "pending"
        ];
      };
    assert expect "system がない Host の既定" (removeAttrs here.hosts.account-only [ "home" ]) {
      defaultDeployment = null;
      deployments = [ ];
      system = null;
    };
    assert expect "既定の deployment がない Host" elsewhere.hosts.mac.defaultDeployment null;
    # 構成を、それを見分ける値で引く。
    assert expect "Home の構成" (target here.hosts.machine.home.primary.dark) {
      name = "machine--primary";
      eval = "homeConfigurations.machine--primary.drv.drvPath";
      ready = true;
    };
    assert expect "まだ評価できない NixOS の system" (target here.hosts.machine.system.targets.pending.dark) {
      name = "machine--pending";
      eval = "nixosConfigurations.machine--pending.drv.drvPath";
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
