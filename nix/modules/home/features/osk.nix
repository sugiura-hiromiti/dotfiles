{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.features.osk;
in
{
  imports = [ ../../shared/features/osk.nix ];

  config = lib.mkIf cfg.active {
    dotfiles = {
      programs = {
        wvkbd = {
          enable = true;
        };
      };
    };
    home = {
      packages = [
        (pkgs.writeShellScriptBin "osk-toggle" ''
          exec ${config.dotfiles.programs.wvkbd.toggleCommand}
        '')
      ];
    };
  };
}
