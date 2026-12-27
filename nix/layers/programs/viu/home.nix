# terminal に画像を表示する viu。
{
  layers.programs.viu.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.viu ];
    };
}
