{ lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    (mkFeature {
      name = "aiTools";
      description = "AI-assisted development tools";
    })
  ];
}
