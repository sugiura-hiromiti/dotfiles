# media を再生し、加工する app。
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
          description = "mpv を要求するかどうか。";
        };

        graphics.krita.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Krita を要求するかどうか。";
        };

        cli.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "command line の app（viu・ImageMagick・Tesseract・ZBar・FFmpeg・gifski・yt-dlp）を要求するかどうか。";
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
        ] (_: lib.mkIf cfg.cli.enable "dotfiles.features.media.cli.enable で選んでいる")
        // {
          mpv = lib.mkIf cfg.mpv.enable "dotfiles.features.media.mpv.enable で選んでいる";
          krita = lib.mkIf cfg.graphics.krita.enable "dotfiles.features.media.graphics.krita.enable で選んでいる";
        };
    };
}
