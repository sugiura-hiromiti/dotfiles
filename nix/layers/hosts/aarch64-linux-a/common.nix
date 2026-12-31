{
  layers.hosts.aarch64-linux-a.common.dotfiles = {
    features = {
      ai-tools.enable = true;
      cli.enable = true;
      desktop-integration = {
        enable = true;
        browser.provider = "glide";
        fileChooser.provider = "termfilechooser";
      };
      desktop-shell.enable = true;
      file-associations.enable = true;
      game.enable = true;
      media.enable = true;
      session-gui.enable = true;
      terminal = {
        enable = true;
        provider = "kitty";
      };
    };
    programs.noctalia.ddc.enable = true;
  };
}
