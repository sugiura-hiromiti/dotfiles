{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "ironbar";
  description = "the repository-managed Ironbar configuration";
  implementation.xdg.configFile."ironbar" = {
    source = ./config;
    recursive = true;
  };
}
