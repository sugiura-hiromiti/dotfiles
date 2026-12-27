# OBS Studio と、NDI のための plugin の DistroAV。Homebrew の cask と、
# plugin の tap で入れる。
{
  layers.programs.obs.darwin =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.obs.active {
        dotfiles.base.homebrew = {
          casks = [
            "obs"
            "distroav/tap/distroav"
          ];
          taps = [ "distroav/tap" ];
        };
      };
    };
}
