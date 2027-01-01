{ config, ... }:
let
  terminal = config.programs.terminal-exec;
  command = [
    "sh"
    "-lc"
    (terminal.mkCommand { appId = "dotfiles.terminal.tiled"; })
  ];
in
{
  programs.niri = {
    startup.terminal = { inherit command; };
    binds.terminal = {
      key = "Mod+T";
      title = "Open a Terminal";
      inherit command;
    };
    windowRules.terminal-floating = {
      inherit (terminal) appId;
      floating = true;
      width = 0.8;
      height = 0.6;
    };
  };
}
