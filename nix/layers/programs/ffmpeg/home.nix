# FFmpeg, the converter and recorder of audio and video.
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
