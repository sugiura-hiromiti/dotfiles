# The plan of `update`: what its script chooses from on a platform, `system`.
# It comes from `configurations`, as the mechanism has them
# (`nix/loader/assembly.nix`), and `networkNames`, the name that each Host has
# on the network.
{ lib }:
{
  layers.tools.update.values.plan =
    {
      system,
      configurations,
      networkNames,
    }:
    let
      # How the script switches to a configuration of each class: a command that
      # asks for the rights first, and the one that takes the configuration as
      # its last argument.
      policies = {
        home = {
          authorize = [ ];
          switch = [
            "nix"
            "run"
            "nixpkgs#home-manager"
            "--"
            "switch"
            "--flake"
          ];
        };
        nixos = {
          authorize = [
            "sudo"
            "-v"
          ];
          switch = [
            "sudo"
            "nixos-rebuild"
            "switch"
            "--flake"
          ];
        };
        darwin = {
          authorize = [
            "sudo"
            "-v"
          ];
          switch = [
            "sudo"
            "-H"
            "nix"
            "--extra-experimental-features"
            "nix-command flakes"
            "run"
            "nix-darwin"
            "--"
            "switch"
            "--flake"
          ];
        };
      };

      onSystem = lib.mapAttrs (_: lib.filterAttrs (_: one: one.system == system)) configurations;
      hosts = lib.unique (
        lib.concatMap (ones: map (one: one.identity.host) (lib.attrValues ones)) (lib.attrValues onSystem)
      );

      # The targets of `ones`, configurations of `class` of one Host, by `part`,
      # the account or the deployment, by theme and by session.
      targets =
        class: part: ones:
        lib.foldl' lib.recursiveUpdate { } (
          lib.mapAttrsToList (
            name:
            {
              identity,
              attrPath,
              ready,
              ...
            }:
            lib.setAttrByPath
              [
                identity.${part}
                identity.runtime.theme
                identity.runtime.session
              ]
              (
                policies.${class}
                // {
                  inherit name ready;
                  eval = lib.concatMapStringsSep "." lib.strings.escapeNixIdentifier (attrPath ++ [ "drvPath" ]);
                }
              )
          ) ones
        );

      # What the script needs of `host`, with its primary account.
      hostPlan =
        host:
        let
          own = lib.mapAttrs (_: lib.filterAttrs (_: one: one.identity.host == host)) onSystem;
          # The class of its system, if it has one.
          kind = lib.findFirst (class: own.${class} != { }) null [
            "nixos"
            "darwin"
          ];
          homes = lib.attrValues own.home;
          systems = lib.optionals (kind != null) (lib.attrValues own.${kind});
          # The first of `ones` whose `mark` says that it is the default one.
          marked = mark: ones: lib.findFirst (one: one.default.${mark}) null ones;
          sessions = map (one: one.identity.runtime.session) (homes ++ systems);
          defaultSession = (marked "session" (homes ++ systems)).identity.runtime.session;
          defaultSystem = marked "deployment" systems;
        in
        {
          # A system has the primary account of its Host.
          primaryAccount =
            (if systems == [ ] then marked "account" homes else lib.head systems).identity.account;
          plan = {
            inherit defaultSession;
            # The session of the machine, where the Host has it.
            autoSession = lib.genAttrs [ "gui" "tty" ] (
              session: if lib.elem session sessions then session else defaultSession
            );
            deployments = lib.unique (map (one: one.identity.deployment) systems);
            defaultDeployment = if defaultSystem == null then null else defaultSystem.identity.deployment;
            home = targets "home" "account" own.home;
            system =
              if kind == null then
                null
              else
                {
                  inherit kind;
                  targets = targets kind "deployment" own.${kind};
                };
          };
        };
      plans = lib.genAttrs hosts hostPlan;

      # The names that a person may call a Host by: its own, and the one that it
      # has on the network.
      aliases = lib.concatMap (
        host:
        map (alias: lib.nameValuePair alias host) (
          lib.unique [
            host
            networkNames.${host}
          ]
        )
      ) hosts;
    in
    {
      aliases =
        lib.throwIfNot (lib.allUnique (map (alias: alias.name) aliases))
          "Two Hosts on `${system}` have one name, so `update` cannot tell them apart: ${
            lib.concatMapStringsSep ", " (alias: "${alias.name} (${alias.value})") aliases
          }."
          (lib.listToAttrs aliases);
      # TODO: Treat account -> host as an update-time selection hint, not yet as
      # a domain invariant. Revisit ambiguity handling after host/account semantics
      # are formally defined in the host model
      defaultHosts = lib.listToAttrs (
        lib.mapAttrsToList (host: { primaryAccount, ... }: lib.nameValuePair primaryAccount host) plans
      );
      hosts = lib.mapAttrs (_: { plan, ... }: plan) plans;
      themeByHour = lib.listToAttrs (
        map (
          hour:
          lib.nameValuePair (lib.fixedWidthNumber 2 hour) (if hour >= 6 && hour < 18 then "light" else "dark")
        ) (lib.range 0 23)
      );
    };
}
