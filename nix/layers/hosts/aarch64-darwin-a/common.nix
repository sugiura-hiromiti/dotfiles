{
  layers.hosts.aarch64-darwin-a.common.dotfiles.features = {
    ai-tools.enable = true;
    cli.enable = true;
    darwin-apps.enable = true;
    desktop-integration = {
      enable = true;
      browser.provider = "glide";
    };
    file-associations.enable = true;
    game.enable = true;
    media.enable = true;
    terminal = {
      enable = true;
      provider = "kitty";
    };
  };
}
