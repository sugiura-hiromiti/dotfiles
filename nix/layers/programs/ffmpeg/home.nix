# audio と video を変換し、録音・録画する FFmpeg。
{
  layers.programs.ffmpeg.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.ffmpeg.active {
        home.packages = [ pkgs.ffmpeg ];
      };
    };
}
