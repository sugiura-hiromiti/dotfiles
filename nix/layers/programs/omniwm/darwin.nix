# OmniWM, the tiling window manager of macOS, with the Homebrew cask and its
# tap.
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
