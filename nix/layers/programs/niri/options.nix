# GUI の session に足すもの。有効な項目を、名前の順に使う。Host が項目の値を
# 替えるときは、`lib.mkForce` で書く。
{ lib, library, ... }:
let
  inherit (library.tables) tableOf command;
in
{
  absoluteInputOutput = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    description = "touchscreen と tablet の入力を当てる output。null なら、niri に任せる。";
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

  portals = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          package = lib.mkOption {
            type = lib.types.package;
            description = ''
              次の 3 つを持つ package。
              - `share/xdg-desktop-portal/portals/<name>.portal`
              - その `DBusName` が指す D-Bus service
              - その `SystemdService` が指す systemd の user unit
            '';
          };
          interfaces = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            description = "ほかの backend より優先する interface。";
          };
        };
      }
    );
    default = { };
    description = "user の portal backend。`.portal` の file の名前で引く。";
  };
}
