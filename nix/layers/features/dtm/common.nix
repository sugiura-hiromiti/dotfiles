# Feature の dtm。音楽制作の環境。Host は、JACK を使うかどうかを、
# どの構成にも共通に選ぶ。Home の部分は、REAPER と Geonkick と plugin を
# 要求し、NixOS の部分は、base の単位 `audio` を調整する。
{
  layers.features.dtm.common =
    { lib, pkgs, ... }:
    {
      options.dotfiles.features.dtm.jack.enable = lib.mkOption {
        type = lib.types.bool;
        default = pkgs.stdenv.hostPlatform.isLinux;
        defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isLinux";
        description = ''
          Whether to use PipeWire's JACK compatibility on Linux. It turns on the
          JACK of base audio, which installs pw-jack in NixOS and Home and the
          JACK tools in NixOS, and Home gives REAPER PipeWire's JACK libraries.
          Disabling stops only what this Feature turns on; JACK support that is
          configured independently is kept.
        '';
      };
    };
}
