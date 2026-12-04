{ lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    (mkFeature {
      name = "osk";
      description = "the on-screen keyboard";
      gui = true;
    })
  ];
}
