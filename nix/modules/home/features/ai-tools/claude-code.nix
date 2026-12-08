{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.aiTools.claudeCode;

  serenaMcp = config.programs.mcp.servers.serena;
  claudeSerenaMcp = {
    inherit (serenaMcp) command;
    type = "stdio";
    args = serenaMcp.args ++ [
      "--context"
      cfg.mcp.serena.context
      "--project-from-cwd"
    ];
  };
in
implementFeature {
  inherit config;
  name = "aiTools";
  options = {
    dotfiles = {
      features = {
        aiTools = {
          claudeCode = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Whether to install Claude Code.";
            };
            package = lib.mkOption {
              type = lib.types.package;
              default = pkgs.claude-code;
              defaultText = lib.literalExpression "pkgs.claude-code";
              description = "Claude Code package";
            };
            mcp = {
              serena = {
                context = lib.mkOption {
                  type = lib.types.str;
                  default = "claude-code";
                  description = "Serena context passed to the Claude Code MCP server.";
                };
              };
            };
          };
        };
      };
    };
  };
  implementation = lib.mkIf cfg.enable {
    programs = {
      claude-code = {
        enable = true;
        enableMcpIntegration = true;
        settings = {
          autoCompactWindow = 300000;
          env = {
            CLAUDE_CODE_EFFORT_LEVEL = "max";
          };
          theme = "auto";
          model = "opus";
          skipDangerousModePermissionPrompt = true;
          # effortLevel = "max";
          # modelSettings = {
          #   "claude-opus-5-5" = {
          #     effortLevel = "max";
          #   };
          permissions = {
            defaultMode = "bypassPermissions";
            deny =
              let
                secretFiles = [ ];
                destructiveCommands = [
                  "Bash(rm *)"
                  "Bash(dd *)"
                  "Bash(mkfs*)"
                  "Bash(> /dev/*)"
                ];
                git = [ "Bash(git *)" ];
              in
              secretFiles ++ destructiveCommands ++ git;
          };
        };
        # statusLine = pkgs.writeShellScript "dummy";
        # hooks = { };
        mcpServers = lib.optionalAttrs (config.programs.mcp.servers ? serena) {
          serena = claudeSerenaMcp;
        };
        inherit (cfg) package;
      };
    };
  };
}
