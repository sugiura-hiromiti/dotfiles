# Commands that signal the wvkbd service of this Program. The NixOS osk Feature
# imports this file too, so that the input method shows and hides the keyboard.
{ pkgs }:
let
  signal =
    name: "${pkgs.systemd}/bin/systemctl --user kill --kill-whom=main --signal=${name} wvkbd.service";
in
{
  show = signal "SIGUSR2";
  hide = signal "SIGUSR1";
  toggle = signal "SIGRTMIN";
}
