{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "homerow";
  description = "Homerow";
  implementation.dotfiles.darwin.homebrew.casks = [ "homerow" ];
}
