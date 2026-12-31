{
  layers.hosts.x86_64-linux-a.common.dotfiles = {
    features = {
      ai-tools.enable = true;
      auto-rotation.enable = true;
      cli.enable = true;
      desktop-integration = {
        enable = true;
        browser.provider = "glide";
        fileChooser.provider = "termfilechooser";
      };
      dtm.enable = true;
      file-associations.enable = true;
      game.enable = true;
      media.enable = true;
      noctalia-shell.enable = true;
      osk.enable = true;
      session-gui.enable = true;
      terminal = {
        enable = true;
        provider = "kitty";
      };
    };
    programs.noctalia.ddc.enable = true;
  };
}
