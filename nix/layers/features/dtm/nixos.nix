{
  layers.features.dtm.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.dtm;
    in
    {
      dotfiles.base.audio = {
        alsaTuning.enable = lib.mkDefault true;
        buffer.enable = lib.mkDefault true;
        jack.enable = lib.mkDefault cfg.jack.enable;
      };
    };
}
