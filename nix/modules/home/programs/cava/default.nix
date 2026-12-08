{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "cava";
  description = "CAVA";
  implementation.programs.cava.enable = true;
}
