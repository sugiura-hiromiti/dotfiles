# yt-dlp, the downloader of audio and video from websites.
{
  layers.programs.yt-dlp.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.yt-dlp.active {
        programs.yt-dlp.enable = true;
      };
    };
}
