# hybrid synthesizer の Surge XT。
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
