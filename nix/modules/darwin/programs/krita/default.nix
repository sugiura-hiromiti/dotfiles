{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "krita";
  description = "krita painting application";
  implementation.dotfiles.darwin.homebrew.casks = [ "krita" ];
}
