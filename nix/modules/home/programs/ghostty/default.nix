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
  name = "ghostty";
  description = "Ghostty with the repository-managed configuration";
  implementation = {
    # pkgs.ghostty is for Linux only. pkgs.ghostty-bin is the upstream app.
    home.packages = [
      (if pkgs.stdenv.hostPlatform.isDarwin then pkgs.ghostty-bin else pkgs.ghostty)
    ];
    xdg.configFile."ghostty" = {
      source = ./config;
      recursive = true;
    };
  };
}
