{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "zoxide";
  description = "zoxide";
  implementation.programs.zoxide = {
    enable = true;
    enableNushellIntegration = true;
  };
}
