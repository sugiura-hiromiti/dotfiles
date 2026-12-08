{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "starship";
  description = "Starship";
  implementation.programs.starship = {
    enable = true;
    settings.battery.display = [
      { threshold = 20; }
    ];
    enableNushellIntegration = true;
  };
}
