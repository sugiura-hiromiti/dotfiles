{
  config,
  layers,
  library,
  ...
}:
let
  inherit (library.settings) defaults;
  inherit (layers.programs.mcp.values) serenaWith;
  cfg = config.dotfiles.programs.claude-code;
in
{
  dotfiles.programs.claude-code.settings = defaults {
    autoCompactWindow = 300000;
    env.CLAUDE_CODE_EFFORT_LEVEL = "max";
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

  programs.claude-code = {
    enable = true;
    enableMcpIntegration = true;
    mcpServers = serenaWith config.programs.mcp.servers [
      "--context"
      "claude-code"
      "--project-from-cwd"
    ];
    inherit (cfg) settings;
  };
}
