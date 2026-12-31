# 共有の `servers` にある Serena に、client ごとの引数を足したもの。
# Serena がなければ、空。
{ lib, ... }:
{
  layers.programs.mcp.values.serenaWith =
    servers: args:
    lib.optionalAttrs (servers ? serena) {
      serena = {
        inherit (servers.serena) command;
        args = servers.serena.args ++ args;
      };
    };
}
