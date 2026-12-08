{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "translate-shell";
  description = "translate-shell";
  implementation.programs.translate-shell.enable = true;
}
