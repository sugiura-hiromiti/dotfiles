{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "docker-desktop";
  description = "Docker Desktop";
  implementation.dotfiles.darwin.homebrew.casks = [ "docker-desktop" ];
}
