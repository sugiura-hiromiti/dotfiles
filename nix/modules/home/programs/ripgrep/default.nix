{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "ripgrep";
  description = "ripgrep";
  implementation.programs.ripgrep = {
    enable = true;
    arguments = [
      "--smart-case"
      "-."
      "-L"
    ];
  };
}
