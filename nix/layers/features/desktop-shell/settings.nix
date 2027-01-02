{ layers, ... }:
let
  inherit (layers.programs.noctalia.values) commands;
  # 押すたびに開いたり閉じたりするので、押し続けても繰り返さない。
  panel = spawn: {
    _props.repeat = false;
    inherit spawn;
  };
  # 音量と明るさの key は、lock 画面でも使える。
  control = spawn: {
    _props.allow-when-locked = true;
    inherit spawn;
  };
in
{
  programs.niri.settings = {
    _children = [ { spawn-at-startup = commands.start; } ];
    binds = {
      "Mod+Space" = panel commands.toggleLauncher;
      "Mod+C" = panel commands.toggleClipboard;
      "Mod+Escape" = panel commands.toggleSession;
      "Mod+N".spawn = commands.clearActiveNotifications;
      "XF86AudioRaiseVolume" = control commands.volumeUp;
      "XF86AudioLowerVolume" = control commands.volumeDown;
      "Shift+XF86AudioRaiseVolume" = control commands.micVolumeUp;
      "Shift+XF86AudioLowerVolume" = control commands.micVolumeDown;
      "XF86MonBrightnessUp" = control commands.brightnessUp;
      "XF86MonBrightnessDown" = control commands.brightnessDown;
    };
  };
}
