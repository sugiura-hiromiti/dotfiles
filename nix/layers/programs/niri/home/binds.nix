# window と workspace を動かす key。Mod は Super（window の中で動かした Niri では
# Alt）。ほかの Program を動かす key は、Feature が足す。
let
  # 1 度に workspace をいくつも越えないように、間を空ける。
  slowly = action: action // { _props.cooldown-ms = 150; };
in
{
  dotfiles.programs.niri.settings.binds = {
    "Mod+O" = {
      _props.repeat = false;
      toggle-overview = { };
    };

    "Mod+Q".close-window = { };

    "Mod+H".focus-column-left = { };
    "Mod+J".focus-window-or-workspace-down = { };
    "Mod+K".focus-window-or-workspace-up = { };
    "Mod+L".focus-column-right = { };

    "Mod+Ctrl+H".spawn-sh =
      "niri msg action consume-or-expel-window-left; niri msg action move-floating-window -x -50";
    "Mod+Ctrl+J".move-window-down-or-to-workspace-down = { };
    "Mod+Ctrl+K".move-window-up-or-to-workspace-up = { };
    "Mod+Ctrl+L".spawn-sh =
      "niri msg action consume-or-expel-window-right; niri msg action move-floating-window -x +50";

    "Mod+Shift+K".focus-monitor-previous = { };
    "Mod+Shift+J".focus-monitor-next = { };

    "Mod+Shift+H".move-column-to-monitor-previous = { };
    "Mod+Shift+L".move-column-to-monitor-next = { };

    "Mod+Shift+Ctrl+K".move-workspace-up = { };
    "Mod+Shift+Ctrl+J".move-workspace-down = { };
    "Mod+Shift+Ctrl+H".move-workspace-to-monitor-previous = { };
    "Mod+Shift+Ctrl+L".move-workspace-to-monitor-next = { };

    "Mod+WheelScrollDown" = slowly { focus-workspace-down = { }; };
    "Mod+WheelScrollUp" = slowly { focus-workspace-up = { }; };
    "Mod+Ctrl+WheelScrollDown" = slowly { move-column-to-workspace-down = { }; };
    "Mod+Ctrl+WheelScrollUp" = slowly { move-column-to-workspace-up = { }; };

    "Mod+WheelScrollRight".focus-column-right = { };
    "Mod+WheelScrollLeft".focus-column-left = { };
    "Mod+Ctrl+WheelScrollRight".move-column-right = { };
    "Mod+Ctrl+WheelScrollLeft".move-column-left = { };

    # app の中と同じように、Shift を押しながら回すと、横に動く。
    "Mod+Shift+WheelScrollDown".focus-column-right = { };
    "Mod+Shift+WheelScrollUp".focus-column-left = { };
    "Mod+Ctrl+Shift+WheelScrollDown".move-column-right = { };
    "Mod+Ctrl+Shift+WheelScrollUp".move-column-left = { };

    "Mod+R".switch-preset-column-width = { };
    "Mod+Shift+R".switch-preset-window-height = { };
    "Mod+F".fullscreen-window = { };
    "Mod+Shift+F".toggle-windowed-fullscreen = { };

    "Mod+Shift+C".center-column = { };
    "Mod+Ctrl+C".center-visible-columns = { };

    "Mod+Minus".set-column-width = "-5%";
    "Mod+Equal".set-column-width = "+5%";
    "Mod+Shift+Minus".set-window-height = "-5%";
    "Mod+Shift+Equal".set-window-height = "+5%";

    "Mod+Shift+A".toggle-window-floating = { };
    "Mod+A".switch-focus-between-floating-and-tiling = { };

    "Mod+W".toggle-column-tabbed-display = { };

    "Mod+P".screenshot = { };

    "Mod+Shift+E".quit = { };

    "Mod+Shift+P".power-off-monitors = { };
  };
}
