{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  alacritty = lib.getExe config.dotfiles.base.providers.terminal.alacritty.package;
in
mkProgram {
  inherit config;
  name = "alacritty";
  description = "alacritty terminal emulator";
  always = {
    dotfiles.base.providers = {
      terminal = {
        alacritty = {
          package = pkgs.alacritty;
          appId = "Alacritty";
          desktopId = "Alacritty.desktop";
          mkCommand =
            {
              appId ? null,
              withCommand ? false,
              ...
            }:
            lib.escapeShellArgs (
              [ alacritty ]
              ++ lib.optionals (appId != null) [
                "--class"
                appId
              ]
              ++ lib.optional withCommand "-e"
            );
        };
      };
    };
  };
  implementation = {
    xdg.configFile."alacritty" = {
      source = ./config;
      recursive = true;
    };
  };
}
