# BetterDisplay, the display manager of macOS.
{
  layers.programs.betterdisplay.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.betterdisplay.active {
        home.packages = [ pkgs.betterdisplay ];
      };
    };
}
