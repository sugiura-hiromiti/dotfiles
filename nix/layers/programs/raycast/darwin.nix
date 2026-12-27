# launcher の Raycast。Homebrew の cask で入れる。
{
  layers.programs.raycast.darwin =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.raycast.active {
        dotfiles.base.homebrew.casks = [ "raycast" ];
      };
    };
}
