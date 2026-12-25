{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.dtm;
in
implementFeature {
  inherit config;
  name = "dtm";
  imports = [ ../../shared/features/dtm.nix ];

  implementation.dotfiles.base.audio = {
    alsaTuning.enable = lib.mkDefault true;
    buffer.enable = lib.mkDefault true;
    jack.enable = lib.mkDefault cfg.jack.enable;
  };
}
