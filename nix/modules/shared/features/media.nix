{ lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    (mkFeature {
      name = "media";
      description = "media playback and media-processing tools";
      options.webPlayback.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Whether the Browser that desktop integration selects sends web
          pages to mpv, if it has an adapter (ff2mpv in Firefox and Glide).
          Then it requests mpv.
        '';
      };
    })
  ];
}
