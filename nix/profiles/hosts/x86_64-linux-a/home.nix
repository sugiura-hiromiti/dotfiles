{
  config,
  lib,
  ...
}:
let
  gui = config.dotfiles.runtime.session == "gui";
in
{
  programs = {
    noctalia = lib.mkIf gui {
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
  dotfiles = {
    features = {
      osk = {
        enable = lib.mkDefault gui;
      };
    };
    programs = {
      niri = lib.mkIf gui {
        absoluteInputOutput = lib.mkDefault "eDP-1";
      };
    };
  };
}
