{ lib, pkgs }:
let
  # Fake runtime contexts, with the names that the fixtures use.
  runtimeContexts = {
    defaults = {
      theme = "light";
      session = "gui";
    };
    themes = lib.genAttrs [ "light" "dark" ] (theme: {
      inherit theme;
    });
    sessions = lib.genAttrs [ "gui" "tty" ] (session: {
      inherit session;
    });
  };
  registry = import ../../lib/hosts.nix {
    inherit lib runtimeContexts;
    hostDir = ../fixtures/hosts;
  };
  targets = import ../../lib/targets.nix {
    inherit lib;
    inherit (registry) hosts hostNames;
    runtime = import ../../lib/runtime.nix { inherit lib runtimeContexts; };
    targetNames = import ../../lib/target-names.nix { inherit lib; };
  };
  invalidRegistry = hostDir: import ../../lib/hosts.nix { inherit lib runtimeContexts hostDir; };
  names = entries: map (entry: entry.name) entries;
  forHost = host: entries: lib.filter (entry: entry.config.host == host) entries;
  fails = value: !(builtins.tryEval (builtins.deepSeq value true)).success;
in
assert
  registry.facterRelativePath "pending" "vm"
  == "nix/profiles/hosts/pending/deployments/vm/facter.json";
assert !registry.hosts.pending.deployments.vm.facterReady;
assert registry.hosts.ready.deployments.vm.facterReady;
assert !registry.hosts.multi.deployments.pending.facterReady;
assert registry.hosts.multi.deployments.ready.facterReady;
assert !(registry.hosts.multi ? facterPath);
assert !(registry.hosts.darwin-multi.deployments.first ? facterReady);
assert names (forHost "pending" targets.declaredNixosTargetEntries) == [ "pending--deployment-vm" ];
assert names (forHost "ready" targets.readyNixosTargetEntries) == [ "ready--deployment-vm" ];
assert forHost "pending" targets.readyNixosTargetEntries == [ ];
assert builtins.length (forHost "multi" targets.declaredNixosTargetEntries) == 8;
assert builtins.length (forHost "multi" (targets.mkTargetConfigEntries "home")) == 4;
assert
  names (forHost "multi" targets.readyNixosTargetEntries) == [
    "multi--deployment-ready--theme-dark--session-tty"
    "multi--deployment-ready--theme-dark--session-gui"
    "multi--deployment-ready--theme-light--session-tty"
    "multi--deployment-ready--theme-light--session-gui"
  ];
assert
  names (targets.mkReadyTargetConfigEntries "darwin") == [
    "darwin-multi--deployment-first"
    "darwin-multi--deployment-second"
  ];
assert
  map (host: host.host) (targets.declaredNixosHostsForSystem "aarch64-linux") == [
    "multi"
    "pending"
    "ready"
  ];
assert targets.declaredNixosHostsForSystem "x86_64-linux" == [ ];
assert
  targets.defaultTarget {
    target = "nixos";
    hostName = "pending";
  } == "pending--deployment-vm";
assert
  targets.defaultTarget {
    target = "nixos";
    hostName = "multi";
    deploymentName = "ready";
  } == "multi--deployment-ready--theme-dark--session-tty";
assert
  targets.defaultTarget {
    target = "home";
    hostName = "multi";
  } == "multi--account-admin--theme-dark--session-tty";
assert fails (
  targets.defaultTarget {
    target = "nixos";
    hostName = "multi";
  }
);
assert fails (invalidRegistry ../fixtures/invalid-hosts/no-deployments).hosts.bad;
assert fails (invalidRegistry ../fixtures/invalid-hosts/bad-default).hosts.bad;
pkgs.runCommandLocal "facter-readiness-test" { } ''touch "$out"''
