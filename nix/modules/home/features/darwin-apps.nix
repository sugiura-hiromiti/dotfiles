# The Home implementation of darwinApps: the applications from Nix. The Darwin
# implementation requests the ones that Homebrew installs.
{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  apps = [
    "betterdisplay"
    "ghostty"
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
