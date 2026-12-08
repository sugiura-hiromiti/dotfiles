{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "nix-index-database";
  description = "nix-index-database and comma";
  # It enables itself instead of waiting for a request.
  always.dotfiles.programs.nix-index-database.enable = lib.mkDefault true;
  implementation.programs.nix-index-database.comma.enable = true;
}
