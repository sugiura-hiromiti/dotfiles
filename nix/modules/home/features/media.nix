{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.features.media;
in
{
  options.dotfiles.features.media = {
    enable = lib.mkEnableOption "media playback and media-processing tools";

    mpv.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Whether Media requests the mpv program (`dotfiles.programs.mpv.enable`).
        Adjust mpv settings through `programs.mpv.config`.
      '';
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

    firefoxIntegration = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = config.programs.firefox.enable;
        defaultText = lib.literalExpression "config.programs.firefox.enable";
        description = "Whether to register media-related Firefox native messaging hosts.";
      };
      ff2mpvPackage = lib.mkOption {
        type = lib.types.package;
        default = pkgs.ff2mpv-rust;
        defaultText = lib.literalExpression "pkgs.ff2mpv-rust";
        description = "ff2mpv native messaging host package.";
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
        description = "Media default applications registered with xdg.mimeApps.";
      };
    };
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      (lib.mkIf cfg.cli.enable {
        home.packages = cfg.cli.packages;
      })

      (lib.mkIf cfg.mpv.enable {
        assertions = [
          {
            assertion = config.dotfiles.programs.mpv.enable;
            message = "dotfiles.features.media.mpv.enable requires dotfiles.programs.mpv.enable; set dotfiles.features.media.mpv.enable = false to use Media without mpv.";
          }
        ];

        dotfiles.programs.mpv.enable = lib.mkDefault true;
      })

      (lib.mkIf cfg.graphics.krita.enable {
        assertions = [
          {
            assertion = config.dotfiles.programs.krita.enable;
            message = "dotfiles.features.media.graphics.krita.enable requires dotfiles.programs.krita.enable; set dotfiles.features.media.graphics.krita.enable = false to use Media without Krita.";
          }
        ];

        dotfiles.programs.krita.enable = lib.mkDefault true;
      })

      (lib.mkIf cfg.firefoxIntegration.enable {
        assertions = [
          {
            assertion = config.programs.firefox.enable;
            message = "dotfiles.features.media.firefoxIntegration requires programs.firefox.enable.";
          }
        ];

        programs.firefox.nativeMessagingHosts = [
          cfg.firefoxIntegration.ff2mpvPackage
        ];
      })

      (lib.mkIf cfg.mimeApps.enable {
        assertions = [
          {
            assertion = pkgs.stdenv.hostPlatform.isLinux;
            message = "dotfiles.features.media.mimeApps is Linux-only.";
          }
        ];

        xdg.mimeApps = {
          enable = true;
          defaultApplications = cfg.mimeApps.defaultApplications;
        };
      })
    ]
  );
}
