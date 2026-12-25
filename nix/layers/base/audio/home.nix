# The Home part of audio: pw-jack, PipeWire's JACK compatibility, for the
# programs of the user.
{
  layers.base.audio.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.dotfiles.base.audio.jack.enable =
        lib.mkEnableOption "pw-jack, PipeWire's JACK compatibility";

      config = lib.mkIf config.dotfiles.base.audio.jack.enable {
        home.packages = [ pkgs.pipewire.jack ];
      };
    };
}
