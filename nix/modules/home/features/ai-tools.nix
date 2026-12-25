# The skills come from the inputs i-have-adhd, interview-me and urd, which the
# Home assembly passes as arguments, and from `ai-tools/skills/`, the own
# skills of the user.
{
  config,
  lib,
  iHaveAdhdSkill,
  interviewMeSkill,
  urdSkill,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.aiTools;
in
implementFeature {
  inherit config;
  name = "aiTools";
  imports = [ ../../shared/features/ai-tools.nix ];

  options.dotfiles.features.aiTools = {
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

  implementation.dotfiles.programs = {
    claude-code.requestedBy = lib.mkIf cfg.claudeCode.enable {
      aiTools = "dotfiles.features.aiTools.claudeCode.enable selects it";
    };
    codex = {
      requestedBy = lib.mkIf cfg.codex.enable {
        aiTools = "dotfiles.features.aiTools.codex.enable selects it";
      };
      skillsDirectory = ./ai-tools/skills;
      skills = {
        # Codex may use it without being asked.
        i-have-adhd.implicit = "${iHaveAdhdSkill}/skills/i-have-adhd";
        interview-me.withInstructions = {
          directory = "${interviewMeSkill}/skills/interview-me";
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
        urd.directory = "${urdSkill}/skills/urd";
      };
    };
    antigravity-cli = {
      requestedBy = lib.mkIf cfg.antigravity-cli.enable {
        aiTools = "dotfiles.features.aiTools.antigravity-cli.enable selects it";
      };
    };
    gh.requestedBy.aiTools = "the GitHub MCP server gets its token from gh";
    mcp.requestedBy.aiTools = "the agents share its servers";
  };
}
