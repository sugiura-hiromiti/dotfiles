{ config, ... }:
let
  inherit (config.library.settings) defaults;
in
{
  layers.programs.claude-code.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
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
    {
      options.dotfiles.programs.claude-code = {
        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.claude-code;
          defaultText = lib.literalExpression "pkgs.claude-code";
          description = "Claude Code の package。";
        };
        settings = lib.mkOption {
          # 上流の option の型。
          inherit (pkgs.formats.json { }) type;
          default = { };
          description = "Claude Code の設定。この Program の既定値に、key ごとに重ねる。";
        };
        mcp = {
          serena = {
            context = lib.mkOption {
              type = lib.types.str;
              default = "claude-code";
              description = "Serena に渡す `--context` の値。";
            };
          };
        };
      };

      config = {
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
    };
}
