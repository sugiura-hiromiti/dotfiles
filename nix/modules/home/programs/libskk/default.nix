{
  config,
  lib,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "libskk";
  description = "the repository-managed libskk configuration";
  gui = true;
  implementation.xdg.configFile."libskk" = {
    source = ./config;
    recursive = true;
  };
}
