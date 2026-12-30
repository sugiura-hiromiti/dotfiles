{
  layers.base.audio.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.dotfiles.base.audio.jack.enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "PipeWire を JACK として使わせる `pw-jack` を入れるかどうか。";
      };

      config = lib.mkIf config.dotfiles.base.audio.jack.enable {
        home.packages = [ pkgs.pipewire.jack ];
      };
    };
}
