# The NixOS part of dtm: base audio tuned for music production, and its JACK
# while the JACK of dtm is on.
{
  layers.features.dtm.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.dtm;
    in
    {
      config = lib.mkIf cfg.active {
        dotfiles.base.audio = {
          alsaTuning.enable = lib.mkDefault true;
          buffer.enable = lib.mkDefault true;
          jack.enable = lib.mkDefault cfg.jack.enable;
        };
      };
    };
}
