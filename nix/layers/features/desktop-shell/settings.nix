{ layers, ... }:
let
  inherit (layers.programs.noctalia.values) commands;
  # 押すたびに開いたり閉じたりするので、押し続けても繰り返さない。
  panel = command: {
    inherit command;
    repeat = false;
  };
  # 音量と明るさの key は、lock 画面でも使える。
  control = command: {
    inherit command;
    allowWhenLocked = true;
  };
in
{
  programs.niri = {
    startup.desktop-shell.command = commands.start;
    binds = {
      "Mod+Space" = panel commands.toggleLauncher;
      "Mod+C" = panel commands.toggleClipboard;
      "Mod+Escape" = panel commands.toggleSession;
      "Mod+N".command = commands.clearActiveNotifications;
      "XF86AudioRaiseVolume" = control commands.volumeUp;
      "XF86AudioLowerVolume" = control commands.volumeDown;
      "Shift+XF86AudioRaiseVolume" = control commands.micVolumeUp;
      "Shift+XF86AudioLowerVolume" = control commands.micVolumeDown;
      "XF86MonBrightnessUp" = control commands.brightnessUp;
      "XF86MonBrightnessDown" = control commands.brightnessDown;
    };
  };
}
