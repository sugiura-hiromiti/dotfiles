{
  dotfiles = {
    features = {
      terminal.provider = "kitty";
      desktopIntegration = {
        browser.provider = "glide";
        fileChooser.provider = "termfilechooser";
      };
      media.graphics.krita.enable = true;
      noctaliaShell.ddc.enable = true;
    };
    programs.libskk.enable = true;
  };
}
