{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
in
implementFeature {
  inherit config;
  name = "desktopIntegration";
  imports = [
    ../../shared/features/desktop-integration.nix
    ./desktop-integration/browser.nix
    ./desktop-integration/file-chooser.nix
    ./desktop-integration/org-protocol.nix
    ./desktop-integration/mime-apps.nix
  ];
}
