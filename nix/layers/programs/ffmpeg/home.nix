# audio と video を変換し、録音・録画する FFmpeg。
{ pkgs, ... }:
{
  home.packages = [ pkgs.ffmpeg ];
}
