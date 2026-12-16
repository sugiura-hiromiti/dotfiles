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
  name = "krita";
  description = "krita painting application";
  gui = true;
  # Darwin installs Krita with the Homebrew cask in
  # nix/modules/darwin/programs/krita.
  platforms = [ "linux" ];
  implementation.home.packages = [ pkgs.krita ];
}
