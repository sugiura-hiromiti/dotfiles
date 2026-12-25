# The Feature ai-tools: AI-assisted development tools. Its Home requests the
# agents, Claude Code, Codex and Antigravity CLI, with gh and mcp, and gives
# Codex its skills: from the inputs i-have-adhd, interview-me and urd, and
# from `skills/`, the own skills of the user. Its NixOS requests nix-agent.
{
  i-have-adhd,
  interview-me,
  urd,
  ...
}:
{
  layers.features.ai-tools.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.ai-tools;
    in
    {
      options.dotfiles.features.ai-tools = {
        claudeCode.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to request Claude Code.";
        };
        codex.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to request Codex.";
        };
        antigravity-cli = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Whether to request Antigravity CLI.";
          };
        };
      };

      config = lib.mkMerge [
        {
          dotfiles.features.ai-tools.requests = {
            claude-code = lib.mkIf cfg.claudeCode.enable "dotfiles.features.ai-tools.claudeCode.enable selects it";
            codex = lib.mkIf cfg.codex.enable "dotfiles.features.ai-tools.codex.enable selects it";
            antigravity-cli = lib.mkIf cfg.antigravity-cli.enable "dotfiles.features.ai-tools.antigravity-cli.enable selects it";
            gh = "the GitHub MCP server gets its token from gh";
            mcp = "the agents share its servers";
          };
        }

        (lib.mkIf cfg.active {
          dotfiles.programs.codex = {
            skillsDirectory = ./skills;
            skills = {
              # Codex may use it without being asked.
              i-have-adhd.implicit = "${i-have-adhd}/skills/i-have-adhd";
              interview-me.withInstructions = {
                directory = "${interview-me}/skills/interview-me";
                instructions = ''
                  ## Codex installation policy

                  For this installation, apply the interview protocol at the beginning of
                  every interactive task, even when the initial request appears clear,
                  informational, or mechanical. This policy overrides the "When NOT to
                  Use" conditions and loading constraints that would skip an interactive
                  task based on its clarity or kind. Run the protocol once per task, not
                  again on every follow-up turn. Skip it only when the user explicitly asks
                  to skip or end it, or when higher-priority instructions require
                  non-interactive execution.
                '';
              };
              urd.directory = "${urd}/skills/urd";
            };
          };
        })
      ];
    };
}
