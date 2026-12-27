# launcher の Raycast。Homebrew の cask で入れる。
{
  layers.programs.raycast.darwin = {
    dotfiles.base.homebrew.casks = [ "raycast" ];
  };
}
