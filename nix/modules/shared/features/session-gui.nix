{ lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    (mkFeature {
      name = "sessionGui";
      description = "the graphical session";
      gui = true;
      platforms = [ "linux" ];
      options = {
        session = lib.mkOption {
          type = lib.types.enum [ "niri" ];
          default = "niri";
          description = "Graphical session of this Feature. NixOS provides it, and Home configures it for the user.";
        };
      };
    })
  ];
}
