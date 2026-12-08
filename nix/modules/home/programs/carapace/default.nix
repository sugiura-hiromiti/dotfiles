{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "carapace";
  description = "Carapace";
  implementation.programs.carapace = {
    enable = true;
    enableNushellIntegration = true;
  };
}
