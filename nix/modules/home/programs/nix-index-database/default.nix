{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "nix-index-database";
  description = "nix-index-database and comma";
  implementation.programs.nix-index-database.comma.enable = true;
}
