# CAVA, the audio visualizer.
{
  layers.programs.cava.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.cava.active {
        programs.cava.enable = true;
      };
    };
}
