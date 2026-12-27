# 絵を描く app の Krita。Homebrew の cask で入れる。
{
  layers.programs.krita.darwin = {
    dotfiles.base.homebrew.casks = [ "krita" ];
  };
}
