# web site から audio と video を download する yt-dlp。
{
  layers.programs.yt-dlp.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.yt-dlp.active {
        programs.yt-dlp.enable = true;
      };
    };
}
