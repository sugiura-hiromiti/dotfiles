{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "prismlauncher";
  description = "PrismLauncher";
  implementation.programs.prismlauncher.enable = lib.mkDefault true;
}
