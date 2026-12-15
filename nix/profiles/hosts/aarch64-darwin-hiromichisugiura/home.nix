{
  dotfiles = {
    programs = {
      # nixpkgs' wrapper makes Claude Code trust only the system store, and
      # this Mac's store alone does not verify Anthropic's hosts.
      claude-code.settings.env.CLAUDE_CODE_CERT_STORE = "bundled,system";
      # desktopIntegration is Linux-only until Phase 4, so browser.provider
      # selects nothing on Darwin. Request Glide directly until then.
      glide.enable = true;
    };
  };
}
