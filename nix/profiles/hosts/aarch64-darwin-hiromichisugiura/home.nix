{
  dotfiles = {
    features.terminal.provider = "kitty";
    # desktopIntegration is Linux-only until Phase 4, so browser.provider
    # selects nothing on Darwin. Request Glide directly until then.
    programs.glide.enable = true;
  };
}
