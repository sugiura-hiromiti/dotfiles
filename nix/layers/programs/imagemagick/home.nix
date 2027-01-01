# command line で画像を編集し、変換する ImageMagick。
{ pkgs, ... }:
{
  home.packages = [ pkgs.imagemagick ];
}
