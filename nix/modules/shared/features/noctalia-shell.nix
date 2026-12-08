{ lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    (mkFeature {
      name = "noctaliaShell";
      description = "Noctalia Shell";
      gui = true;
      platforms = [ "linux" ];
    })
  ];
}
