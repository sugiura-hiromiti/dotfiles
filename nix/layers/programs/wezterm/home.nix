# terminal emulator の WezTerm。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  wezterm = lib.getExe config.dotfiles.programs.terminal-exec.package;
in
{
  dotfiles.programs.terminal-exec = {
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

  home.packages = [ config.dotfiles.programs.terminal-exec.package ];
  xdg.configFile."wezterm" = {
    source = ./config;
    recursive = true;
  };
}
