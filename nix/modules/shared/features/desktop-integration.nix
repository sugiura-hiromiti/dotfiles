{ lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    (mkFeature {
      name = "desktopIntegration";
      description = "desktop integration";
      gui = true;
      platforms = [ "linux" ];
    })
  ];
}
