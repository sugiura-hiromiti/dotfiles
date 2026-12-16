{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "omniwm";
  description = "OmniWM";
  implementation.dotfiles.darwin.homebrew = {
    casks = [ "BarutSRB/tap/omniwm" ];
    taps = [ "BarutSRB/tap" ];
  };
}
