{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.fcitx5;
in
mkProgram {
  inherit config;
  name = "fcitx5";
  description = "additional Fcitx 5 user packages";

  options.packages = lib.mkOption {
    type = lib.types.listOf lib.types.package;
    default = [ ];
    description = "Additional Fcitx 5 user packages to install.";
  };

  implementation.home.packages = cfg.packages;
}
