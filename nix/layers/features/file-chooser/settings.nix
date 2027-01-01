# FileChooser の portal。terminal の中の Yazi で file を選ばせる。
{ config, ... }:
let
  terminal = config.programs.terminal-exec;
in
{
  programs.termfilechooser = {
    fileManager.package = config.programs.yazi.package;
    terminal = {
      inherit (terminal) package;
      command = terminal.mkCommand {
        wait = true;
        withCommand = true;
      };
    };
  };
}
