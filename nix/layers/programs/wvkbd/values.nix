# The commands that signal the wvkbd service of this unit, from the packages
# of a configuration. The old NixOS osk Feature reads this file by path until
# it moves, so that the input method shows and hides the keyboard.
{
  layers.programs.wvkbd.values.signals =
    pkgs:
    let
      signal =
        name: "${pkgs.systemd}/bin/systemctl --user kill --kill-whom=main --signal=${name} wvkbd.service";
    in
    {
      show = signal "SIGUSR2";
      hide = signal "SIGUSR1";
      toggle = signal "SIGRTMIN";
    };
}
