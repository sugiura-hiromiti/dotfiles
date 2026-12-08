{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "aria2";
  description = "aria2";
  implementation.programs.aria2.enable = true;
}
