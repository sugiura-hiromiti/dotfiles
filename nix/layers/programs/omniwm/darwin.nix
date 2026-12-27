# macOS の tiling window manager の OmniWM。Homebrew の cask と、
# その tap で入れる。
{
  layers.programs.omniwm.darwin =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.omniwm.active {
        dotfiles.base.homebrew = {
          casks = [ "BarutSRB/tap/omniwm" ];
          taps = [ "BarutSRB/tap" ];
        };
      };
    };
}
