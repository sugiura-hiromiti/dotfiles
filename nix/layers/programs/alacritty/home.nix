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

  # Darwin では、Catppuccin の連携が自動では有効にならないので、
  # ここで有効にする。
  catppuccin.alacritty.enable = true;
  programs.alacritty = {
    # session が動かすものと同じ package。
    inherit (config.dotfiles.programs.terminal-exec) package;
    enable = true;
    settings = lib.importTOML ./config/alacritty.toml;
  };
}
