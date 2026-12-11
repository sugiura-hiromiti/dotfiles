# xdg-terminal-exec, the proposed Default Terminal Execution Specification.
# GIO starts desktop entries with Terminal=true, such as Yazi's, through it.
{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.terminal-exec;
in
mkProgram {
  inherit config;
  name = "terminal-exec";
  description = "xdg-terminal-exec";
  gui = true;
  platforms = [ "linux" ];

  options.desktopIds = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = ''
      Desktop file IDs of the Terminals that xdg-terminal-exec tries, in order
      of decreasing priority. Without one, it falls back to its own search.
    '';
  };

  implementation.xdg.terminal-exec = {
    enable = true;
    settings = lib.mkIf (cfg.desktopIds != [ ]) { default = cfg.desktopIds; };
  };
}
