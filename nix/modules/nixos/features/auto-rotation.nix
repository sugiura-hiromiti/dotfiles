{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
in
implementFeature {
  inherit config;
  name = "autoRotation";
  imports = [ ../../shared/features/auto-rotation.nix ];

  implementation.dotfiles.programs.iio-niri.requestedBy.autoRotation =
    "iio-niri rotates the output with the sensor";
}
