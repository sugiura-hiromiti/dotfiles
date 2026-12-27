# audio plugin 集の Calf。
{
  layers.programs.calf.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.calf ];
    };
}
