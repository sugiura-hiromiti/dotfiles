# The Feature dtm: digital music production tools. A Host selects its JACK in
# every configuration. The Home part requests REAPER, Geonkick and the
# plugins; the NixOS part tunes base audio.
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
