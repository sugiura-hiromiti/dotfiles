# The Feature osk: the on-screen keyboard. It requests wvkbd, and the bar of
# the session gets a button that shows or hides it.
{
  layers.features.osk.home =
    { config, lib, ... }:
    {
      config = lib.mkMerge [
        { dotfiles.features.osk.requests.wvkbd = "osk shows and hides wvkbd"; }

        (lib.mkIf config.dotfiles.features.osk.active {
          dotfiles.base.session.barButtons.osk = lib.mapAttrs (_: lib.mkDefault) {
            glyph = "keyboard";
            tooltip = "Toggle on-screen keyboard";
            command = [ "osk-toggle" ];
          };
        })
      ];
    };
}
