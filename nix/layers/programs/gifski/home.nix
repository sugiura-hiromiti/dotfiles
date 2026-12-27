# GIF animation の encoder の gifski。
{
  layers.programs.gifski.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.gifski ];
    };
}
