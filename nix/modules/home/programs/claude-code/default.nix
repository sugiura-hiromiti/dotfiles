{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  inherit (import ../../../../lib/settings.nix { inherit lib; }) defaults;
  cfg = config.dotfiles.programs.claude-code;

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
mkProgram {
  inherit config;
  name = "claude-code";
  description = "Claude Code";

  options = {
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.claude-code;
      defaultText = lib.literalExpression "pkgs.claude-code";
      description = "Claude Code package";
    };
    settings = lib.mkOption {
      # The type of the upstream option.
      inherit (pkgs.formats.json { }) type;
      default = { };
      description = "Claude Code settings, merged with the ones that this Program defines.";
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

  implementation = {
    dotfiles.programs.claude-code.settings = defaults {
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

    programs = {
      claude-code = {
        enable = true;
        enableMcpIntegration = true;
        # statusLine = pkgs.writeShellScript "dummy";
        # hooks = { };
        mcpServers = lib.optionalAttrs (config.programs.mcp.servers ? serena) {
          serena = claudeSerenaMcp;
        };
        inherit (cfg) package settings;
      };
    };
  };
}
