# The Darwin implementation of darwinApps: the applications that Homebrew
# installs. The Home implementation requests the ones from Nix.
{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  apps = [
    "docker-desktop"
    "homerow"
    "krita"
    "obs"
    "omniwm"
    "raycast"
  ];
in
implementFeature {
  inherit config;
  name = "darwinApps";
  imports = [ ../../shared/features/darwin-apps.nix ];

  implementation.dotfiles.programs = lib.genAttrs apps (_: {
    requestedBy.darwinApps = "it is one of the apps of darwinApps";
  });
}
