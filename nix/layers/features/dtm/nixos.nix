# dtm の NixOS の部分。base の単位 `audio` を、音楽制作のために調整する。
# dtm の JACK が有効なら、`audio` の JACK も有効にする。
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
