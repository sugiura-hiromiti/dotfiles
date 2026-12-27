# macOS の tiling window manager の OmniWM。Homebrew の cask と、
# その tap で入れる。
{
  layers.programs.omniwm.darwin = {
    dotfiles.base.homebrew = {
      casks = [ "BarutSRB/tap/omniwm" ];
      taps = [ "BarutSRB/tap" ];
    };
  };
}
