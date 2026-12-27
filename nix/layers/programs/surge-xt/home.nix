# hybrid synthesizer の Surge XT。
{
  layers.programs.surge-xt.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.surge-xt ];
    };
}
