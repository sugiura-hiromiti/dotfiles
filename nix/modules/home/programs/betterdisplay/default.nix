{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "betterdisplay";
  description = "BetterDisplay";
  platforms = [ "darwin" ];
  implementation.home.packages = [ pkgs.betterdisplay ];
}
