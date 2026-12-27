# audio の Home の部分。PipeWire を JACK として使わせる `pw-jack` を、
# 利用者の program のために入れる。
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
