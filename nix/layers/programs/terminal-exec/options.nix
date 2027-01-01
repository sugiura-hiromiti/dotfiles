# 使う terminal。選んだ terminal の Program が埋める。
{ lib, ... }:
{
  package = lib.mkOption {
    type = lib.types.package;
    description = "terminal の package。";
  };
  appId = lib.mkOption {
    type = lib.types.str;
    description = "window の、既定の application ID。";
  };
  desktopId = lib.mkOption {
    type = lib.types.str;
    description = "package が入れる desktop entry の desktop file ID。";
  };
  mkCommand = lib.mkOption {
    type = lib.types.functionTo lib.types.str;
    description = ''
      terminal を起動する、shell 用に escape した command を返す。
      型では確かめられないので、terminal の Program が、次の引数の意味を守る。
      - `appId`（既定は null）：window の application ID。
      - `wait`（既定は false）：true なら、中で動かす command が終わるまで
        終わらない。false でも、切り離すとは限らない。
      - `withCommand`（既定は false）：true なら、中で動かす program と
        その引数を、呼び出す側が後ろに足せる。false なら、そのための
        flag を付けない。
    '';
  };
}
