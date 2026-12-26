# The Hosts and their configurations, as the tools read them until the tools
# move (docs/flake-modules.md 5). It takes the units of the Hosts, the values
# of the themes and the sessions that the base unit `identity` holds, and the
# configurations that the mechanism makes (`nix/loader/assembly.nix`).
{ lib }:
{
  units,
  runtime,
  configurations,
}:
let
  hosts = lib.mapAttrs (
    host: unit:
    let
      inherit (unit) interface values;
      # The theme or the session that a person means who names none: the one
      # of every Host, where this one has it.
      preferred = default: names: if lib.elem default names then default else lib.head names;
    in
    {
      inherit host;
      inherit (interface) system targets;
      targetHost = host;
      # The names that a person may call the Host by: its own, and the one that
      # its system has on the network.
      matchNames = lib.unique [
        host
        (values.hostName or host)
      ];
      systemTargetKind = lib.findFirst (target: target != "home") null interface.targets;
      primaryAccountName = interface.primaryAccount;
      deploymentNames = interface.deployments;
      defaultDeploymentName = interface.defaultDeployment;
      runtime = {
        defaultTheme = preferred runtime.defaults.theme interface.runtime.themes;
        defaultSession = preferred runtime.defaults.session interface.runtime.sessions;
        targetAxes.session = lib.length interface.runtime.sessions > 1;
      };
    }
  ) units;

  # The configurations of `target`, a class: also the NixOS systems whose
  # deployment has no report yet, which `facterReady` tells.
  mkTargetConfigEntries =
    target:
    lib.mapAttrsToList (name: one: {
      inherit name;
      config = {
        inherit (one) system;
        inherit (one.identity) host;
        targetHost = one.identity.host;
        accountName = one.identity.account;
        deploymentName = one.identity.deployment;
        themeName = one.identity.runtime.theme;
        sessionName = one.identity.runtime.session;
        facterReady = one.ready;
      }
      // lib.optionalAttrs (target == "nixos") {
        accounts.primary = one.identity.account;
        facterRelativePath = one.report;
      };
    }) configurations.${target};
in
{
  inherit hosts mkTargetConfigEntries;

  hostNames = lib.attrNames hosts;

  declaredNixosTargetEntries = mkTargetConfigEntries "nixos";

  declaredNixosHostsForSystem =
    system:
    lib.filter (host: host.system == system && host.systemTargetKind == "nixos") (lib.attrValues hosts);

  targetConfigNamesForSystem =
    target: system:
    map (entry: entry.name) (
      lib.filter (entry: entry.config.system == system && entry.config.facterReady) (
        mkTargetConfigEntries target
      )
    );

  # The name of the configuration of `target` that a person means who names a
  # Host, and maybe one of its deployments.
  defaultTarget =
    {
      target,
      hostName,
      deploymentName ? hosts.${hostName}.defaultDeploymentName,
    }:
    let
      host = hosts.${hostName};
      wanted = {
        host = hostName;
        accountName = host.primaryAccountName;
        deploymentName = if target == "home" then null else deploymentName;
        themeName = host.runtime.defaultTheme;
        sessionName = host.runtime.defaultSession;
      };
      found = lib.findFirst (entry: lib.intersectAttrs wanted entry.config == wanted) null (
        mkTargetConfigEntries target
      );
    in
    lib.throwIf (found == null)
      "The Host `${hostName}` has no default configuration of `${target}`. With several deployments, name one, or set `defaultDeployment` in the `interface` of the Host."
      found.name;
}
