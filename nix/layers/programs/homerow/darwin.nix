# macOS の click と scroll を keyboard でする Homerow。Homebrew の cask で
# 入れる。
{
  layers.programs.homerow.darwin =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.homerow.active {
        dotfiles.base.homebrew.casks = [ "homerow" ];
      };
    };
}
