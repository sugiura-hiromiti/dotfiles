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
    programs = {
      # SKK is used alongside Hazkey (nixos.nix).
      libskk.enable = true;
      niri = {
        absoluteInputOutput = "eDP-1";
      };
      noctalia = {
        settings = {
          bar = {
            main = {
              monitor = {
                "eDP-1" = {
                  auto_hide = false;
                  smart_auto_hide = false;
                };
              };
            };
          };
        };
      };
    };
  };
}
