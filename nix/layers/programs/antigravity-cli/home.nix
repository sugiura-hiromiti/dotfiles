# The Antigravity CLI, with the Serena server of the agents.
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
      serenaMcp = config.programs.mcp.servers.serena;
      antigravitySerenaMcp = {
        inherit (serenaMcp) command;
        args = serenaMcp.args ++ [
          "start-mcp-server"
          "--context=${cfg.mcp.serena.context}"
        ];
      };
    in
    {
      options.dotfiles.programs.antigravity-cli = {
        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.antigravity-cli;
          defaultText = lib.literalExpression "pkgs.antigravity-cli";
          description = "Antigravity cli package";
        };
        settings = lib.mkOption {
          inherit (pkgs.formats.json { }) type;
          default = { };
          description = "Antigravity settings, merged with the ones that this Program defines";
        };
        mcp = {
          serena = {
            context = lib.mkOption {
              type = lib.types.str;
              default = "antigravity";
              description = "Serena context passed to the Antigravity MCP server";
            };
          };
        };
      };

      config = lib.mkIf config.dotfiles.programs.antigravity-cli.active {
        programs = {
          antigravity-cli = {
            enable = true;
            mcpServers = lib.optionalAttrs (config.programs.mcp.servers ? serena) {
              serena = antigravitySerenaMcp;
            };
          };
        };
      };
    };
}
