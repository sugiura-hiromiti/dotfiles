{
  layers.features.noctalia-shell.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.noctalia-shell;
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
      options.dotfiles.features.noctalia-shell.ddc.enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "画面の明るさを、DDC で変えられるようにするかどうか。";
      };

      config.dotfiles = {
        features.noctalia-shell.requests.noctalia = "noctalia-shell が動かす shell";

        programs.noctalia.ddc.enable = lib.mkDefault cfg.ddc.enable;

        base.session = {
          startup.noctalia.command = lib.mkDefault [ "noctalia" ];
          binds = lib.mapAttrs (_: lib.mapAttrs (_: lib.mkDefault)) {
            noctalia-launcher = panel "Mod+Space" "launcher";
            noctalia-clipboard = panel "Mod+C" "clipboard";
            noctalia-session = panel "Mod+Escape" "session";
            noctalia-notification-clear = {
              key = "Mod+N";
              command = message [ "notification-clear-active" ];
            };
            noctalia-volume-up = control "XF86AudioRaiseVolume" "volume-up";
            noctalia-volume-down = control "XF86AudioLowerVolume" "volume-down";
            noctalia-mic-volume-up = control "Shift+XF86AudioRaiseVolume" "mic-volume-up";
            noctalia-mic-volume-down = control "Shift+XF86AudioLowerVolume" "mic-volume-down";
            noctalia-brightness-up = control "XF86MonBrightnessUp" "brightness-up";
            noctalia-brightness-down = control "XF86MonBrightnessDown" "brightness-down";
          };
        };
      };
    };
}
