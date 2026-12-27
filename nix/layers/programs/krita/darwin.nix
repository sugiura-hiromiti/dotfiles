# 絵を描く app の Krita。Homebrew の cask で入れる。
{
  layers.programs.krita.darwin =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.krita.active {
        dotfiles.base.homebrew.casks = [ "krita" ];
      };
    };
}
