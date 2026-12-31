{
  layers.features.desktop-shell.home =
    { lib, ... }:
    let
      # 動いている shell に、IPC で届く command。
      message =
        arguments:
        [
          "noctalia"
          "msg"
        ]
        ++ arguments;
      # 押すたびに開いたり閉じたりするので、押し続けても繰り返さない。
      panel = key: name: {
        inherit key;
        command = message [
          "panel-toggle"
          name
        ];
        repeat = false;
      };
      # 音量と明るさの key は、lock 画面でも使える。
      control = key: action: {
        inherit key;
        command = message [ action ];
        allowWhenLocked = true;
      };
    in
    {
      dotfiles.base.session = {
        startup.desktop-shell.command = lib.mkDefault [ "noctalia" ];
        binds = lib.mapAttrs (_: lib.mapAttrs (_: lib.mkDefault)) {
          desktop-shell-launcher = panel "Mod+Space" "launcher";
          desktop-shell-clipboard = panel "Mod+C" "clipboard";
          desktop-shell-session = panel "Mod+Escape" "session";
          desktop-shell-notification-clear = {
            key = "Mod+N";
            command = message [ "notification-clear-active" ];
          };
          desktop-shell-volume-up = control "XF86AudioRaiseVolume" "volume-up";
          desktop-shell-volume-down = control "XF86AudioLowerVolume" "volume-down";
          desktop-shell-mic-volume-up = control "Shift+XF86AudioRaiseVolume" "mic-volume-up";
          desktop-shell-mic-volume-down = control "Shift+XF86AudioLowerVolume" "mic-volume-down";
          desktop-shell-brightness-up = control "XF86MonBrightnessUp" "brightness-up";
          desktop-shell-brightness-down = control "XF86MonBrightnessDown" "brightness-down";
        };
      };
    };
}
