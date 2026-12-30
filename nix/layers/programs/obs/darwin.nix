# OBS Studio と、NDI のための plugin の DistroAV。
{
  layers.programs.obs.darwin = {
    dotfiles.base.homebrew = {
      casks = [
        "obs"
        "distroav/tap/distroav"
      ];
      taps = [ "distroav/tap" ];
    };
  };
}
