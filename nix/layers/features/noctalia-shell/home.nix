# Feature の noctalia-shell。Noctalia を要求する。`ddc.enable` が true なら、
# DDC での明るさの調整も使えるようにする。session は、この shell を起動し、
# その panel と操作を key に割り当てる。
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
      # panel は、押すたびに開いたり閉じたりするので、key を押し続けても
      # 繰り返さないようにする。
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
      options.dotfiles.features.noctalia-shell.ddc.enable =
        lib.mkEnableOption "Noctalia DDC brightness integration";

      config = lib.mkMerge [
        { dotfiles.features.noctalia-shell.requests.noctalia = "noctalia-shell runs Noctalia"; }

        (lib.mkIf cfg.active {
          dotfiles = {
            programs.noctalia.ddc.enable = lib.mkDefault cfg.ddc.enable;

            # session は、この shell を起動し、その panel と操作を key に
            # 割り当てる。どの欄も既定値なので、Host は、ほかを残したまま、
            # 1 つの欄を置き換えたり、1 つの項目を止めたりできる。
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
        })
      ];
    };
}
