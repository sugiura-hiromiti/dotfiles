# synthv1, the polyphonic subtractive synthesizer.
{
  layers.programs.synthv1.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.synthv1.active {
        home.packages = [ pkgs.synthv1 ];
      };
    };
}
