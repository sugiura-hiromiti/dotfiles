{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.media;
  # The Browser of Web Playback: the selected one, if it has an adapter.
  browser =
    let
      inherit (config.dotfiles.features.desktopIntegration.browser) selected;
    in
    if
      lib.elem selected [
        "firefox"
        "glide"
      ]
    then
      selected
    else
      null;
in
implementFeature {
  inherit config;
  name = "media";
  imports = [ ../../shared/features/media.nix ];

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

    cli = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to install media-related command-line tools.";
      };
      packages = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = with pkgs; [
          viu
          imagemagick
          tesseract
          zbar
          ffmpeg
          gifski
          yt-dlp
        ];
        description = "Media-related command-line packages.";
      };
    };
  };

  implementation = lib.mkMerge [
    (lib.mkIf cfg.cli.enable {
      home.packages = cfg.cli.packages;
    })

    (lib.mkIf cfg.mpv.enable {
      dotfiles.programs.mpv.requestedBy.media = "dotfiles.features.media.mpv.enable plays media with mpv";
    })

    (lib.mkIf (cfg.webPlayback.enable && browser != null) {
      dotfiles.programs = {
        mpv.requestedBy."media.webPlayback" =
          "dotfiles.features.media.webPlayback.enable sends web pages to mpv";
        ${browser}.ff2mpv = {
          enable = lib.mkDefault true;
          player = config.dotfiles.programs.mpv.package;
        };
      };
    })

    (lib.mkIf cfg.graphics.krita.enable {
      dotfiles.programs.krita.requestedBy.media =
        "dotfiles.features.media.graphics.krita.enable selects it";
    })
  ];
}
