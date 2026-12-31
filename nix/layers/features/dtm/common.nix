# 音楽制作（DTM）の環境。
{
  layers.features.dtm.common =
    { lib, pkgs, ... }:
    {
      options.dotfiles.features.dtm.jack.enable = lib.mkOption {
        type = lib.types.bool;
        default = pkgs.stdenv.hostPlatform.isLinux;
        defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isLinux";
        description = ''
          Linux で、PipeWire を JACK として使うかどうか。NixOS では base の単位
          `audio` の JACK を有効にし、Home では REAPER に PipeWire の JACK の library を
          渡す。false でも、ほかで有効にした JACK は止めない。
        '';
      };
    };
}
