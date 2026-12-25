# Homerow, which clicks and scrolls macOS from the keyboard, with the Homebrew
# cask.
{
  layers.programs.homerow.darwin =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.homerow.active {
        dotfiles.base.homebrew.casks = [ "homerow" ];
      };
    };
}
