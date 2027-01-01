{ config, layers, ... }:
let
  inherit (layers.programs.mcp.values) serenaWith;
in
{
  programs.antigravity-cli = {
    enable = true;
    mcpServers = serenaWith config.programs.mcp.servers [ "--context=antigravity" ];
  };
}
