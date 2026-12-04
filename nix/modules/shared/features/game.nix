{ lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    (mkFeature {
      name = "game";
      description = "game related tools";
      options = {
        prismlauncher.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to enable PrismLauncher with the game feature";
        };
      };
    })
  ];
}
