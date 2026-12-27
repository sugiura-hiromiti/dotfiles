# audio と video を変換し、録音・録画する FFmpeg。
{
  layers.programs.ffmpeg.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.ffmpeg ];
    };
}
