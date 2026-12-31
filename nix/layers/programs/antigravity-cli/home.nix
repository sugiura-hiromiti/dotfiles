{ config, ... }:
let
  inherit (config.layers.programs.mcp.values) serenaWith;
in
{
  layers.programs.antigravity-cli.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.antigravity-cli;
    in
    {
      options.dotfiles.programs.antigravity-cli = {
        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.antigravity-cli;
          defaultText = lib.literalExpression "pkgs.antigravity-cli";
          description = "Antigravity CLI の package。";
        };
        settings = lib.mkOption {
          inherit (pkgs.formats.json { }) type;
          default = { };
          description = "Antigravity CLI の設定。";
        };
        mcp = {
          serena = {
            context = lib.mkOption {
              type = lib.types.str;
              default = "antigravity";
              description = "Serena に渡す `--context` の値。";
            };
          };
        };
      };

      config = {
        programs = {
          antigravity-cli = {
            enable = true;
            mcpServers = serenaWith config.programs.mcp.servers [ "--context=${cfg.mcp.serena.context}" ];
            inherit (cfg) package settings;
          };
        };
      };
    };
}
