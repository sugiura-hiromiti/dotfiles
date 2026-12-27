# macOS の click と scroll を keyboard でする Homerow。Homebrew の cask で
# 入れる。
{
  layers.programs.homerow.darwin = {
    dotfiles.base.homebrew.casks = [ "homerow" ];
  };
}
