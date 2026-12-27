# What a Host declares about its configurations (nix/loader/default.nix 3). Its
# `interface` names its platform, its kinds of configuration, and the values
# that tell its configurations apart, and `declared` lists the configurations
# that they make:
#
# - A Home for each account, theme and session:
#   `<host>--account-<account>`.
# - A system, NixOS or nix-darwin, for each deployment, theme and session:
#   `<host>--deployment-<deployment>`.
#
# Where the Host has several themes, `--theme-<theme>` follows in the name, and
# where it has several sessions, `--session-<session>`. The outputs of the
# flake have these names, so a person who switches, `update` and the installer
# know a configuration by its name. `assembly.nix` makes the configurations.
{ lib }:
{
  # The options of the `interface` of a Host. `systems` holds the platforms of
  # the flake, and `runtime` the themes and the sessions that a configuration
  # may have, as the base unit `identity` holds them in its `values`.
  interface =
    { systems, runtime }:
    { config, ... }:
    let
      inherit (lib) mkOption types;
    in
    {
      options = {
        system = mkOption {
          type = types.enum systems;
          description = "The platform of the Host, one of the `systems` of the flake.";
        };

        targets = mkOption {
          type = types.nonEmptyListOf (
            types.enum [
              "home"
              (if lib.hasSuffix "-darwin" config.system then "darwin" else "nixos")
            ]
          );
          description = "The kinds of configuration that the flake has for the Host: `home`, and the system of its platform, `nixos` or `darwin`.";
        };

        accounts = mkOption {
          type = types.nonEmptyListOf types.str;
          description = "The accounts of the Host, by name.";
        };

        primaryAccount = mkOption {
          type = types.enum config.accounts;
          defaultText = lib.literalMD "the only one of `accounts`";
          description = "The account that a system of the Host has in its `identity`.";
        };

        deployments = mkOption {
          type = types.nonEmptyListOf types.str;
          description = "The deployments of the Host, by name: the machines, real or virtual, that its system runs on. A Host without a system has none.";
        };

        defaultDeployment = mkOption {
          type = types.nullOr (types.enum config.deployments);
          default = if lib.length config.deployments == 1 then lib.head config.deployments else null;
          defaultText = lib.literalMD "the only one of `deployments`, or null";
          description = "The deployment that a person means who names none. With null, one must be named.";
        };

        runtime = {
          themes = mkOption {
            type = types.nonEmptyListOf (types.enum runtime.themes);
            default = [ runtime.defaults.theme ];
            description = "The themes that the Host has configurations of.";
          };

          sessions = mkOption {
            type = types.nonEmptyListOf (types.enum runtime.sessions);
            default = [ runtime.defaults.session ];
            description = "The sessions that the Host has configurations of.";
          };
        };
      };

      config.primaryAccount = lib.mkIf (lib.length config.accounts == 1) (
        lib.mkDefault (lib.head config.accounts)
      );
    };

  # The configurations that the Host `host` declares in `interface`, in a list
  # for each of its `targets`. `defaults` holds the default theme and session
  # of every Host. Each configuration has:
  #
  # - `identity`, the values that tell it apart, as the entry of the base unit
  #   `identity` has them.
  # - `default`, whether its `account` (in a Home) or its `deployment` (in a
  #   system), its `theme` and its `session` are the ones that a person means
  #   who names only the Host. They are the `primaryAccount` and the
  #   `defaultDeployment` of the Host, and the theme and the session of
  #   `defaults`, or the first one of the Host if it does not have that one.
  # - `homes`, in a system: the identities of the Homes of its theme and
  #   session, by account.
  declared =
    defaults: host: interface:
    let
      inherit (interface) accounts runtime targets;
      contexts = lib.cartesianProduct {
        theme = runtime.themes;
        session = runtime.sessions;
      };
      preferred = default: names: if lib.elem default names then default else lib.head names;
      defaultOf = context: {
        theme = context.theme == preferred defaults.theme runtime.themes;
        session = context.session == preferred defaults.session runtime.sessions;
      };
      # The identity of the configuration of `context`, a theme and a session,
      # for the account or the deployment that `part` names.
      identity =
        part: context:
        {
          deployment ? null,
          account,
        }:
        {
          name = lib.concatStringsSep "--" (
            [
              host
              part
            ]
            ++ lib.optional (lib.length runtime.themes > 1) "theme-${context.theme}"
            ++ lib.optional (lib.length runtime.sessions > 1) "session-${context.session}"
          );
          inherit
            host
            deployment
            account
            targets
            ;
          runtime = context;
        };
      homes =
        context:
        lib.genAttrs (lib.optionals (lib.elem "home" targets) accounts) (
          account: identity "account-${account}" context { inherit account; }
        );
      systems = lib.concatMap (
        context:
        map (deployment: {
          identity = identity "deployment-${deployment}" context {
            inherit deployment;
            account = interface.primaryAccount;
          };
          default = defaultOf context // {
            deployment = deployment == interface.defaultDeployment;
          };
          homes = homes context;
        }) interface.deployments
      ) contexts;
    in
    lib.getAttrs targets {
      home = lib.concatMap (
        context:
        lib.mapAttrsToList (account: identity: {
          inherit identity;
          default = defaultOf context // {
            account = account == interface.primaryAccount;
          };
        }) (homes context)
      ) contexts;
      nixos = systems;
      darwin = systems;
    };
}
