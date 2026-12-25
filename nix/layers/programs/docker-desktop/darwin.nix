# Docker Desktop, the cask.
{
  layers.programs.docker-desktop.darwin =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.docker-desktop.active {
        dotfiles.base.homebrew.casks = [ "docker-desktop" ];
      };
    };
}
