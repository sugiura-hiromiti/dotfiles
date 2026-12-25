# Vital, the wavetable synthesizer.
{
  layers.programs.vital.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.vital.active {
        home.packages = [ pkgs.vital ];
      };
    };
}
