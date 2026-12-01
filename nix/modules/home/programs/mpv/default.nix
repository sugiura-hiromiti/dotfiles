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
        ytdl-format = "bestvideo+bestaudio/best";
        hwdec = "auto-safe";
        force-window = "yes";
        save-position-on-quit = "yes";
        keepaspect-window = "yes";
        auto-window-resize = "yes";
        autofit-larger = "80%x80%";
      };
    };
  };
}
