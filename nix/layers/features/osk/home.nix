# Feature の osk。画面に出す keyboard。wvkbd を要求し、その表示を切り替える
# button を、session の bar に足す。
{
  layers.features.osk.home =
    { lib, ... }:
    {
      dotfiles = {
        features.osk.requests.wvkbd = "osk shows and hides wvkbd";
        base.session.barButtons.osk = lib.mapAttrs (_: lib.mkDefault) {
          glyph = "keyboard";
          tooltip = "Toggle on-screen keyboard";
          command = [ "osk-toggle" ];
        };
      };
    };
}
