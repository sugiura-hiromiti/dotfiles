{ config, ... }:
let
  inherit (config.layers.programs.mcp.values) serenaWith;
in
{
  layers.programs.antigravity-cli.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.programs.antigravity-cli;
    in
    {
      options.dotfiles.programs.antigravity-cli.mcp.serena.context = lib.mkOption {
        type = lib.types.str;
        default = "antigravity";
        description = "Serena に渡す `--context` の値。";
      };

      config.programs.antigravity-cli = {
        enable = true;
        mcpServers = serenaWith config.programs.mcp.servers [ "--context=${cfg.mcp.serena.context}" ];
      };
    };
}
