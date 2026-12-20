{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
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
mkProgram {
  inherit config;
  name = "antigravity-cli";
  description = "Antigravity CLI";
  options = {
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
  implementation = {
    programs = {
      antigravity-cli = {
        enable = true;
        mcpServers = lib.optionalAttrs (config.programs.mcp.servers ? serena) {
          serena = antigravitySerenaMcp;
        };
      };
    };
  };
}
