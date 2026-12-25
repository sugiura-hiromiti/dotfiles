# Surge XT, the hybrid synthesizer.
{
  layers.programs.surge-xt.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.surge-xt.active {
        home.packages = [ pkgs.surge-xt ];
      };
    };
}
