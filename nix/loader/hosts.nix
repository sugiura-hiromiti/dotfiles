# Host が、自分の構成について宣言すること（`default.nix` の 3）。
# `interface` には、platform と、構成の種類と、構成を見分ける値を書く。
# `declared` は、そこから決まる構成を並べる。
#
# - Home：account・theme・session の組ごとに 1 つ。
#   名前は `<Host>--account-<account>`。
# - system（NixOS か nix-darwin）：deployment・theme・session の組ごとに
#   1 つ。名前は `<Host>--deployment-<deployment>`。
#
# Host に theme が 2 つ以上あれば、名前の後ろに `--theme-<theme>` が続き、
# session が 2 つ以上あれば、`--session-<session>` が続く。flake の出力もこの
# 名前なので、切り替える人も、`update` も、installer も、
# 名前で構成を見分ける。構成を作るのは `assembly.nix`。
{ lib }:
{
  # Host の `interface` の option。`systems` は、flake の platform。
  # `runtime` は、構成が取れる theme と session で、base の単位 `identity` が
  # `values` に持つ形のまま受け取る。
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

  # Host `host` が `interface` で宣言する構成。`targets` ごとの list で返す。
  # `defaults` は、どの Host にも共通の、既定の theme と session。
  # どの構成も、次のものを持つ。
  #
  # - `identity`：構成を見分ける値。base の単位 `identity` の entry と同じ形。
  # - `default`：`account`（Home だけ）か `deployment`（system だけ）と、
  #   `theme` と、`session` のそれぞれが、Host の名前だけを挙げた人が
  #   指すものかどうか。それは、Host の `primaryAccount` と
  #   `defaultDeployment`、`defaults` の theme と session（Host がそれを
  #   持たなければ、Host の最初のもの）。
  # - `homes`（system だけ）：同じ theme と session の Home の `identity`。
  #   account ごとに持つ。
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
      # `context`（theme と session）の、`part` が指す account か
      # deployment の構成の `identity`。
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
