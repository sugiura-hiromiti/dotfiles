# The Darwin implementation of darwinApps: the applications that Homebrew
# installs. The Home implementation installs the ones from Nix.
{
  config,
  lib,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
in
implementFeature {
  inherit config;
  name = "darwinApps";
  imports = [ ../../shared/features/darwin-apps.nix ];

  implementation = {
    dotfiles.darwin.homebrew = {
      enable = lib.mkDefault true;
      casks = [
        "raycast"
        "homerow"
        "docker-desktop"
        "BarutSRB/tap/omniwm"
        "krita"
        "obs"
        "distroav/tap/distroav"
      ];
      taps = [
        "BarutSRB/tap"
        "distroav/tap"
      ];
    };
  };
}
