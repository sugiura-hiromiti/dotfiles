{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.media;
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

    mimeApps = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = pkgs.stdenv.hostPlatform.isLinux;
        defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isLinux";
        description = "Whether to register media MIME defaults.";
      };
      defaultApplications = lib.mkOption {
        type = lib.types.attrsOf (lib.types.either lib.types.str (lib.types.listOf lib.types.str));
        default = {
          "video/*" = "mpv.desktop";
          "image/*" = "mpv.desktop";
          "audio/*" = "mpv.desktop";
        };
        description = "Media default applications added to `dotfiles.mimeApps.defaultApplications`.";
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

    (lib.mkIf cfg.graphics.krita.enable {
      dotfiles.programs.krita.requestedBy.media =
        "dotfiles.features.media.graphics.krita.enable selects it";
    })

    (lib.mkIf cfg.mimeApps.enable {
      dotfiles.mimeApps = { inherit (cfg.mimeApps) defaultApplications; };
    })
  ];
}
