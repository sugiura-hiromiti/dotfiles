# AI の支援を受ける開発環境。Codex に渡す skill は、input にあるものと、
# 利用者が自分で書いたもの（`skills/`）。
{
  i-have-adhd,
  interview-me,
  urd,
  ...
}:
{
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
}
