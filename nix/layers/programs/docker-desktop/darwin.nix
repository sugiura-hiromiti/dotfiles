# Docker Desktop。Homebrew の cask で入れる。
{
  layers.programs.docker-desktop.darwin =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.docker-desktop.active {
        dotfiles.base.homebrew.casks = [ "docker-desktop" ];
      };
    };
}
