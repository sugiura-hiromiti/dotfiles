{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
in
implementFeature {
  inherit config;
  name = "sessionGui";
  imports = [ ../../shared/features/session-gui.nix ];

  implementation.dotfiles.programs.niri.requestedBy.sessionGui =
    "dotfiles.features.sessionGui.session selects it";
}
