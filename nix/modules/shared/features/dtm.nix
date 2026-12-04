{ lib, pkgs, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    (mkFeature {
      name = "dtm";
      description = "digital music production tools";
      options = {
        jack.enable = lib.mkOption {
          type = lib.types.bool;
          default = pkgs.stdenv.hostPlatform.isLinux;
          defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isLinux";
          description = ''
            Whether to use PipeWire's JACK compatibility on Linux. NixOS provides
            PipeWire audio and pw-jack; Home provides pw-jack and PipeWire's JACK
            libraries to enabled REAPER instances. Disabling stops only this
            Feature's JACK contributions; independently configured JACK support
            is kept.
          '';
        };
      };
    })
  ];
}
