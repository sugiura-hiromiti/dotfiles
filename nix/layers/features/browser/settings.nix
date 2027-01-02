# GUI の session で使う browser。session の始めに起動する。
{ config, lib, ... }:
{
  programs.niri.settings._children = [
    {
      spawn-at-startup = [
        "sh"
        "-lc"
        (lib.escapeShellArg (lib.getExe config.programs.glide.package))
      ];
    }
    # 小窓は、左下に浮かせて、透けさせず、focus も取らせない。Glide は focus を
    # 自分で求めるので、`open-focused` だけでは止まらない。
    {
      window-rule = {
        match._props.title = "^Picture-in-Picture$";
        open-floating = true;
        open-focused = false;
        on-xdg-activate = "ignore";
        default-floating-position._props = {
          x = 0;
          y = 0;
          relative-to = "bottom-left";
        };
        opacity = 1.0;
      };
    }
  ];
}
