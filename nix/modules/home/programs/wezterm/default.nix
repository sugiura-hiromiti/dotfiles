{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  wezterm = lib.getExe config.dotfiles.base.providers.terminal.wezterm.package;
in
mkProgram {
  inherit config;
  name = "wezterm";
  description = "wezterm terminal emulator";
  always = {
    dotfiles.base.providers = {
      terminal = {
        wezterm = {
          package = pkgs.wezterm;
          appId = "org.wezfurlong.wezterm";
          desktopId = "org.wezfurlong.wezterm.desktop";
          mkCommand =
            {
              appId ? null,
              wait ? false,
              ...
            }:
            lib.escapeShellArgs (
              [
                wezterm
                "start"
              ]
              ++ lib.optional wait "--always-new-process"
              ++ lib.optionals (appId != null) [
                "--class"
                appId
              ]
            );
        };
      };
    };
  };
  implementation = {
    xdg = {
      configFile = {
        "wezterm" = {
          source = ./config;
          recursive = true;
        };
      };
    };
  };
}
