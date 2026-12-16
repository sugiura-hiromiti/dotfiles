{
  dotfiles.features = {
    aiTools.enable = true;
    cli.enable = true;
    darwinApps.enable = true;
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
