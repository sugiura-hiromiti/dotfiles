{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "lazygit";
  description = "lazygit";
  implementation.programs.lazygit = {
    enable = true;
    enableNushellIntegration = true;
    shellWrapperName = "lg";
    settings = { };
  };
}
