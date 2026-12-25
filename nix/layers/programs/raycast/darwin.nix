# Raycast, the launcher, with the Homebrew cask.
{
  layers.programs.raycast.darwin =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.raycast.active {
        dotfiles.base.homebrew.casks = [ "raycast" ];
      };
    };
}
