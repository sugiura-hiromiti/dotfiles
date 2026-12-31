{ config, ... }:
let
  inherit (config.layers.programs.mcp.values) serenaWith;
in
{
  layers.programs.antigravity-cli.home =
    { config, ... }:
    {
      programs.antigravity-cli = {
        enable = true;
        mcpServers = serenaWith config.programs.mcp.servers [ "--context=antigravity" ];
      };
    };
}
