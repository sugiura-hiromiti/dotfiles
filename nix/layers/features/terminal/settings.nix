{ config, lib, ... }:
let
  terminal = config.programs.terminal-exec;
  command = [
    "sh"
    "-lc"
    (terminal.mkCommand { appId = "dotfiles.terminal.tiled"; })
  ];
in
{
  programs.niri.settings = {
    _children = [
      { spawn-at-startup = command; }
      {
        window-rule = {
          match._props.app-id = "^${lib.escapeRegex terminal.appId}$";
          open-floating = true;
          default-column-width.proportion = 0.8;
          default-window-height.proportion = 0.6;
        };
      }
    ];
    binds."Mod+T" = {
      _props.hotkey-overlay-title = "Open a Terminal";
      spawn = command;
    };
  };
}
