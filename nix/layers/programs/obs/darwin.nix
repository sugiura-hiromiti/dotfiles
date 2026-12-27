# OBS Studio と、NDI のための plugin の DistroAV。Homebrew の cask と、
# plugin の tap で入れる。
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
