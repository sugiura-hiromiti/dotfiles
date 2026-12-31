{ config, ... }:
let
  inherit (config.library.settings) defaults;
  inherit (config.layers.programs.mcp.values) serenaWith;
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
          permissions = {
            defaultMode = "bypassPermissions";
            deny = [
              "Bash(rm *)"
              "Bash(dd *)"
              "Bash(mkfs*)"
              "Bash(> /dev/*)"
              "Bash(git *)"
            ];
          };
        };

        programs = {
          claude-code = {
            enable = true;
            enableMcpIntegration = true;
            mcpServers = serenaWith config.programs.mcp.servers [
              "--context"
              cfg.mcp.serena.context
              "--project-from-cwd"
            ];
            inherit (cfg) package settings;
          };
        };
      };
    };
}
