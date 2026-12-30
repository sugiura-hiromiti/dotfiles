# macOS の tiling window manager の OmniWM。
{
  layers.programs.omniwm.darwin = {
    dotfiles.base.homebrew = {
      casks = [ "BarutSRB/tap/omniwm" ];
      taps = [ "BarutSRB/tap" ];
    };
  };
}
