# Feature が GUI の session に足すもの。Niri と、bar の Noctalia が、
# 有効な項目を名前の順に使う。
#
# 足す側は、どの欄も `lib.mkDefault` で書く。Host が、普通の優先度で
# 置き換えられるようにするため。そうしないと、list の `command` は、
# つながってしまう。
{ config, ... }:
let
  inherit (config.library.tables) tableOf uniqueField;
in
{
  layers.base.session.home =
    { config, lib, ... }:
    let
      command = lib.mkOption {
        type = lib.types.nonEmptyListOf lib.types.str;
        description = "program とその引数。shell を通さずに実行する。";
      };
    in
    {
      options.dotfiles.base.session = {
        barButtons = lib.mkOption {
          type = tableOf {
            glyph = lib.mkOption {
              type = lib.types.str;
              description = "bar の icon の組にある、icon の名前。";
            };
            tooltip = lib.mkOption {
              type = lib.types.str;
              description = "pointer を重ねている間に出す文字列。";
            };
            inherit command;
          };
          default = { };
          description = "bar に置く、command を実行する button。";
        };

        portals = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = { };
          example."org.freedesktop.impl.portal.FileChooser" = "termfilechooser";
          description = "portal の interface ごとに優先する、Portal Provider（`dotfiles.base.providers.portal`）。";
        };

        startup = lib.mkOption {
          type = tableOf { inherit command; };
          default = { };
          description = "session の始めに起動する program。";
        };

        binds = lib.mkOption {
          type = tableOf {
            key = lib.mkOption {
              type = lib.types.str;
              description = "Niri の書き方の key（`Mod+T` など）。";
            };
            inherit command;
            title = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "hotkey の一覧に出す名前。null なら、session の既定のもの。";
            };
            repeat = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "key を押している間、command を繰り返すかどうか。";
            };
            allowWhenLocked = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "lock 中にも使えるかどうか。";
            };
          };
          default = { };
          description = "command を割り当てる key。1 つの key に、有効な項目は 1 つだけ。";
        };

        windowRules = lib.mkOption {
          type = tableOf {
            appId = lib.mkOption {
              type = lib.types.str;
              description = "対象の window の application ID。全体が一致するもの。";
            };
            floating = lib.mkOption {
              type = lib.types.nullOr lib.types.bool;
              default = null;
              description = "floating で開くかどうか。null なら、session に任せる。";
            };
            width = lib.mkOption {
              type = lib.types.nullOr lib.types.float;
              default = null;
              description = "開いたときの幅の、output に対する割合。null なら、session に任せる。";
            };
            height = lib.mkOption {
              type = lib.types.nullOr lib.types.float;
              default = null;
              description = "開いたときの高さの、output に対する割合。null なら、session に任せる。";
            };
          };
          default = { };
          description = "window の開き方。Niri では後の rule が勝つので、同じ window に当たる rule は、項目の名前の順で決まる。";
        };
      };

      # 1 つの key に 2 つ割り当てると、Niri は設定の全体を拒む。
      config.assertions = [
        (uniqueField {
          path = "dotfiles.base.session.binds";
          field = "key";
          table = config.dotfiles.base.session.binds;
        })
      ];
    };
}
