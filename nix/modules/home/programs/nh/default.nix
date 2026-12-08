{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "nh";
  description = "nh";
  implementation.programs.nh = {
    enable = true;
    clean.enable = true;
  };
}
