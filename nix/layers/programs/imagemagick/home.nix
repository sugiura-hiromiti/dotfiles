# command line で画像を編集し、変換する ImageMagick。
{
  layers.programs.imagemagick.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.imagemagick ];
    };
}
