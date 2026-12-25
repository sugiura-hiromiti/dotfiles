{
  dotfiles.features = {
    ai-tools.enable = true;
    cli.enable = true;
    darwin-apps.enable = true;
    desktopIntegration = {
      enable = true;
      browser.provider = "glide";
    };
    fileAssociations.enable = true;
    game.enable = true;
    media.enable = true;
    terminal = {
      enable = true;
      provider = "kitty";
    };
  };
}
