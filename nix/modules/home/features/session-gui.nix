{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.features.sessionGui;
in
{
  imports = [ ../../shared/features/session-gui.nix ];

  config = lib.mkIf cfg.active {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.isLinux;
        message = "dotfiles.features.sessionGui is Linux-only.";
      }
      {
        assertion = config.dotfiles.programs.niri.enable;
        message = "dotfiles.features.sessionGui.session = niri requires dotfiles.programs.niri.enable.";
      }
    ];

    dotfiles.programs.niri.enable = lib.mkDefault true;
  };
}
