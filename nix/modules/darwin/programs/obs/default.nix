{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "obs";
  description = "OBS Studio with the DistroAV plugin";
  implementation.dotfiles.darwin.homebrew = {
    casks = [
      "obs"
      "distroav/tap/distroav"
    ];
    taps = [ "distroav/tap" ];
  };
}
