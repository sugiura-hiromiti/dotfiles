{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "raycast";
  description = "Raycast";
  implementation.dotfiles.darwin.homebrew.casks = [ "raycast" ];
}
