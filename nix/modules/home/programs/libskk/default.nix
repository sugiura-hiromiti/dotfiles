{
  config,
  lib,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.libskk;
in
{
  imports = [
    (mkProgram {
      name = "libskk";
      description = "the repository-managed libskk configuration";
      gui = true;
    })
  ];

  config = lib.mkIf cfg.active {
    xdg.configFile."libskk" = {
      source = ./config;
      recursive = true;
    };
  };
}
