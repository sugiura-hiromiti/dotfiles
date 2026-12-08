{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "fzf";
  description = "fzf";
  implementation.programs.fzf.enable = true;
}
