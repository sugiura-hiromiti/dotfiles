# 絵を描く app の Krita。nixpkgs から入れる。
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
