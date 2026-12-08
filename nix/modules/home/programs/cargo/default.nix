{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "cargo";
  description = "the Cargo configuration";
  implementation.programs.cargo = {
    enable = true;
    package = null;
    settings.net.git-fetch-with-cli = true;
  };
}
