# Feature の media。media を再生し、加工するための app。
# mpv と、command line の app を要求する。Host が有効にすれば、
# Krita も要求する。
{
  layers.features.media.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.media;
    in
    {
      options.dotfiles.features.media = {
        mpv.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether Media requests the mpv program (`dotfiles.programs.mpv.enable`).";
        };

        graphics.krita.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Whether Media requests the Krita program (`dotfiles.programs.krita.enable`).";
        };

        cli.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether media requests its command-line tools: viu, ImageMagick, Tesseract, ZBar, FFmpeg, gifski and yt-dlp.";
        };
      };

      config.dotfiles.features.media.requests =
        lib.genAttrs [
          "viu"
          "imagemagick"
          "tesseract"
          "zbar"
          "ffmpeg"
          "gifski"
          "yt-dlp"
        ] (_: lib.mkIf cfg.cli.enable "dotfiles.features.media.cli.enable selects it")
        // {
          mpv = lib.mkIf cfg.mpv.enable "dotfiles.features.media.mpv.enable plays media with mpv";
          krita = lib.mkIf cfg.graphics.krita.enable "dotfiles.features.media.graphics.krita.enable selects it";
        };
    };
}
