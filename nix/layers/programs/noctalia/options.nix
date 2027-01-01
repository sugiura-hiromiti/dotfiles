{
  lib,
  pkgs,
  library,
  ...
}:
{
  barButtons = lib.mkOption {
    type = library.tables.tableOf {
      glyph = lib.mkOption {
        type = lib.types.str;
        description = "bar の icon の組にある、icon の名前。";
      };
      tooltip = lib.mkOption {
        type = lib.types.str;
        description = "pointer を重ねている間に出す文字列。";
      };
      inherit (library.tables) command;
    };
    default = { };
    description = "bar に置く、command を実行する button。Feature が足す。";
  };

  settings = lib.mkOption {
    # 上流の option の型のうち、attribute set の形。
    inherit (pkgs.formats.toml { }) type;
    default = { };
    description = "Noctalia の設定。この Program の既定値に、key ごとに重ねる。";
  };
}
