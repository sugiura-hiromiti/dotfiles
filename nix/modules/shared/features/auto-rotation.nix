{ lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    (mkFeature {
      name = "autoRotation";
      description = "automatic screen rotation";
      gui = true;
    })
  ];
}
