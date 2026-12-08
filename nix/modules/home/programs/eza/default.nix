{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "eza";
  description = "eza";
  implementation.programs.eza.enable = true;
}
