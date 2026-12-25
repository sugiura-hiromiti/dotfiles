# OBS Studio, with the DistroAV plugin for NDI, from Homebrew casks and the tap
# of the plugin.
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
