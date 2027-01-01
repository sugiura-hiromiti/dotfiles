# terminal emulator の Alacritty。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  alacritty = lib.getExe config.dotfiles.programs.terminal-exec.package;
in
{
  dotfiles.programs.terminal-exec = {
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

  home.packages = [ config.dotfiles.programs.terminal-exec.package ];
  xdg.configFile."alacritty" = {
    source = ./config;
    recursive = true;
  };
}
