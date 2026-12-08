{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "ghostty";
  description = "the repository-managed Ghostty configuration";
  implementation.xdg.configFile."ghostty" = {
    source = ./config;
    recursive = true;
  };
}
