{
  config,
  lib,
  ...
}:
let
  cfg = config.dotfiles.programs.mpv;
in
{
  options.dotfiles.programs.mpv.enable = lib.mkEnableOption "mpv media player";

  config = lib.mkIf cfg.enable {
    programs.mpv = {
      enable = true;
      # Default each key separately so a Host can adjust single keys through
      # programs.mpv.config without discarding the rest.
      config = lib.mapAttrs (_: lib.mkDefault) {
        ytdl = true;
        ytdl-format = "best";
        hwdec = "auto-safe";
        force-window = "yes";
        save-position-on-quit = "yes";
        keepaspect-window = "yes";
        auto-window-resize = "yes";
        autofit-larger = "30%x30%";
        vo = "gpu-next";
        gpu-api = "auto";
        scale = "spline36";
        cscale = "spline36";
        dscale = "mitchell";
        deband = "yes";
        deband-iterations = 1;
        deband-threshold = 48;
        deband-range = 16;
        dither-depth = "auto";
      };
    };
  };
}
