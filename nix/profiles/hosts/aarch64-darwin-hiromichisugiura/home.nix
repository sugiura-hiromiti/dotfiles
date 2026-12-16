{
  # nixpkgs' wrapper makes Claude Code trust only the system store, and this
  # Mac's store alone does not verify Anthropic's hosts.
  dotfiles.programs.claude-code.settings.env.CLAUDE_CODE_CERT_STORE = "bundled,system";
}
