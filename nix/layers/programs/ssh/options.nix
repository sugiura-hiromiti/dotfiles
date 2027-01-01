{ lib, ... }:
{
  includes = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "設定に include する file。";
  };

  settings = lib.mkOption {
    type = lib.types.raw;
    default = { };
    description = "接続先ごとの設定。";
  };
}
