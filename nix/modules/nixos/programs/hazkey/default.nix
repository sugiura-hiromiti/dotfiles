{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "hazkey";
  description = "Hazkey input method";
  gui = true;
  implementation = {
    services.hazkey.enable = true;
    dotfiles.nixos.inputMethod.inputMethods = lib.mkBefore [ "hazkey" ];
  };
}
