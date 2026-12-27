# Docker Desktop。Homebrew の cask で入れる。
{
  layers.programs.docker-desktop.darwin = {
    dotfiles.base.homebrew.casks = [ "docker-desktop" ];
  };
}
