{ lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    (mkFeature {
      name = "darwinApps";
      description = "Darwin desktop applications";
      platforms = [ "darwin" ];
    })
  ];
}
