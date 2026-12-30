# AI の支援を受ける開発環境。Codex に渡す skill は、input にあるものと、
# 利用者が自分で書いたもの（`skills/`）。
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
          description = "Claude Code を要求するかどうか。";
        };
        codex.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Codex を要求するかどうか。";
        };
        antigravity-cli = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Antigravity CLI を要求するかどうか。";
          };
        };
      };

      config.dotfiles = {
        features.ai-tools.requests = {
          claude-code = lib.mkIf cfg.claudeCode.enable "dotfiles.features.ai-tools.claudeCode.enable で選んでいる";
          codex = lib.mkIf cfg.codex.enable "dotfiles.features.ai-tools.codex.enable で選んでいる";
          antigravity-cli = lib.mkIf cfg.antigravity-cli.enable "dotfiles.features.ai-tools.antigravity-cli.enable で選んでいる";
          gh = "GitHub の MCP server が、token を gh から受け取る";
          mcp = "どの agent も、同じ MCP server を使う";
        };

        programs.codex = {
          skillsDirectory = ./skills;
          skills = {
            # 頼まれなくても、Codex が使ってよい。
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
      };
    };
}
