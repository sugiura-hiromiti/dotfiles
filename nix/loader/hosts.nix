# Host が宣言すること（`interface`）と、そこから決まる構成（`declared`）。
{ lib }:
let
  # どの Host も、すべての theme の構成を持つ。既定は、最初のもの。
  themes = [
    "light"
    "dark"
  ];
in
{
  # Host `host` の `interface` の option。`systems` は、flake の platform。
  interface =
    systems: host:
    { config, ... }:
    let
      inherit (lib) mkOption types;
    in
    {
      options = {
        system = mkOption {
          type = types.enum systems;
          description = "Host の platform。flake の `systems` のどれか。";
        };

        hostName = mkOption {
          type = types.str;
          default = host;
          defaultText = lib.literalMD "Host の名前";
          description = "network での、機器の名前。NixOS の system は、これを機器に付ける。`update` も、これで Host を見分ける。";
        };

        targets = mkOption {
          type = types.nonEmptyListOf (
            types.enum [
              "home"
              (if lib.hasSuffix "-darwin" config.system then "darwin" else "nixos")
            ]
          );
          description = "flake が Host のために持つ構成の種類。`home` と、platform の system（`nixos` か `darwin`）。";
        };

        accounts = mkOption {
          type = types.nonEmptyListOf types.str;
          description = "Host の account の名前。";
        };

        primaryAccount = mkOption {
          type = types.enum config.accounts;
          defaultText = lib.literalMD "`accounts` が 1 つなら、それ";
          description = "Host の system が `identity` に持つ account。";
        };

        deployments = mkOption {
          type = types.nonEmptyListOf types.str;
          description = "Host の deployment（system が動く、実機か仮想機械）の名前。system のない Host にはない。";
        };

        defaultDeployment = mkOption {
          type = types.nullOr (types.enum config.deployments);
          default = if lib.length config.deployments == 1 then lib.head config.deployments else null;
          defaultText = lib.literalMD "`deployments` が 1 つなら、それ。そうでなければ null";
          description = "名指さないときの deployment。null なら、名指さなければならない。";
        };
      };

      config.primaryAccount = lib.mkIf (lib.length config.accounts == 1) (
        lib.mkDefault (lib.head config.accounts)
      );
    };

  # Host `host` が `interface` で宣言する構成。`targets` ごとの list で返す。
  # Home は account と theme の組ごとに、system は deployment と theme の組ごとに
  # 1 つ。どの構成も、次のものを持つ。
  #
  # - `identity`：構成を見分ける値。単位の file は、引数で受け取る。
  # - `default`：それぞれの値が、Host の既定のものかどうか。
  # - `homes`（system だけ）：同じ theme の Home の `identity`。account ごとに持つ。
  declared =
    host: interface:
    let
      inherit (interface) accounts hostName targets;
      # `part` は、account か deployment。flake の出力も、この `name` を使う。
      # `update` と installer と、機器の自動更新（`system.autoUpgrade`）は、名前で
      # 構成を見分ける。変えると、機器を手で 1 度切り替えるまで、自動更新は、前の
      # 名前を探して失敗する。
      identity =
        part: theme:
        {
          deployment ? null,
          account,
        }:
        {
          name = "${host}--${part}--theme-${theme}";
          inherit
            host
            hostName
            deployment
            account
            targets
            theme
            ;
        };
      default = theme: { theme = theme == lib.head themes; };
      homes =
        theme:
        lib.genAttrs (lib.optionals (lib.elem "home" targets) accounts) (
          account: identity "account-${account}" theme { inherit account; }
        );
      systems = lib.concatMap (
        theme:
        map (deployment: {
          identity = identity "deployment-${deployment}" theme {
            inherit deployment;
            account = interface.primaryAccount;
          };
          default = default theme // {
            deployment = deployment == interface.defaultDeployment;
          };
          homes = homes theme;
        }) interface.deployments
      ) themes;
    in
    lib.getAttrs targets {
      home = lib.concatMap (
        theme:
        lib.mapAttrsToList (account: identity: {
          inherit identity;
          default = default theme // {
            account = account == interface.primaryAccount;
          };
        }) (homes theme)
      ) themes;
      nixos = systems;
      darwin = systems;
    };
}
