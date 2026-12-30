# 画面に出す keyboard（on-screen keyboard）。
{
  layers.features.osk.home =
    { lib, ... }:
    {
      dotfiles = {
        features.osk.requests.wvkbd = "osk が、出したり隠したりする keyboard";
        base.session.barButtons.osk = lib.mapAttrs (_: lib.mkDefault) {
          glyph = "keyboard";
          tooltip = "画面の keyboard を出す・隠す";
          command = [ "osk-toggle" ];
        };
      };
    };
}
