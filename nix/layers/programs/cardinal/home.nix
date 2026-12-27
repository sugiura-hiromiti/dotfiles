# VCV Rack を元にした modular synthesizer の Cardinal。
{
  layers.programs.cardinal.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.cardinal ];
    };
}
