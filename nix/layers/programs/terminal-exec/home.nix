# xdg-terminal-exec。GIO は、Yazi のもののような、Terminal=true の
# desktop entry を、これを通して起動する。
{ config, pkgs, ... }:
{
  xdg.terminal-exec = {
    enable = pkgs.stdenv.hostPlatform.isLinux;
    settings.default = [ config.dotfiles.programs.terminal-exec.desktopId ];
  };
}
