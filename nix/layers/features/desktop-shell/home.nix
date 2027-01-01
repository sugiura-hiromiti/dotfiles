{ config, ... }:
let
  inherit (config.layers.programs.noctalia.values) commands;
in
{
  layers.features.desktop-shell.home =
    { lib, ... }:
    let
      # 押すたびに開いたり閉じたりするので、押し続けても繰り返さない。
      panel = key: command: {
        inherit key command;
        repeat = false;
      };
      # 音量と明るさの key は、lock 画面でも使える。
      control = key: command: {
        inherit key command;
        allowWhenLocked = true;
      };
    in
    {
      dotfiles.base.session = {
        startup.desktop-shell.command = lib.mkDefault commands.start;
        binds = lib.mapAttrs (_: lib.mapAttrs (_: lib.mkDefault)) {
          desktop-shell-launcher = panel "Mod+Space" commands.toggleLauncher;
          desktop-shell-clipboard = panel "Mod+C" commands.toggleClipboard;
          desktop-shell-session = panel "Mod+Escape" commands.toggleSession;
          desktop-shell-notification-clear = {
            key = "Mod+N";
            command = commands.clearActiveNotifications;
          };
          desktop-shell-volume-up = control "XF86AudioRaiseVolume" commands.volumeUp;
          desktop-shell-volume-down = control "XF86AudioLowerVolume" commands.volumeDown;
          desktop-shell-mic-volume-up = control "Shift+XF86AudioRaiseVolume" commands.micVolumeUp;
          desktop-shell-mic-volume-down = control "Shift+XF86AudioLowerVolume" commands.micVolumeDown;
          desktop-shell-brightness-up = control "XF86MonBrightnessUp" commands.brightnessUp;
          desktop-shell-brightness-down = control "XF86MonBrightnessDown" commands.brightnessDown;
        };
      };
    };
}
