{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "fd";
  description = "fd";
  implementation.programs.fd.enable = true;
}
