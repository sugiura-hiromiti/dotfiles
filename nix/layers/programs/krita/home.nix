# 絵を描く app の Krita。
{
  layers.programs.krita.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.krita ];
    };
}
