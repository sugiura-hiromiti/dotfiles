# The Feature noctalia-shell: Noctalia Shell. It requests Noctalia, with DDC
# brightness while ddc.enable is set; the session starts the Shell and binds
# its panels and controls.
{
  layers.features.noctalia-shell.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.noctalia-shell;
      # Commands that reach the running Shell over its IPC.
      message =
        arguments:
        [
          "noctalia"
          "msg"
        ]
        ++ arguments;
      # A panel toggles on each press, so holding its key must not repeat.
      panel = key: name: {
        inherit key;
        command = message [
          "panel-toggle"
          name
        ];
        repeat = false;
      };
      # Volume and brightness keys also work on the lock screen.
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

            # The session starts the Shell and binds its panels and controls.
            # Every field is a default, so a Host replaces one field or turns
            # one item off and keeps the rest.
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
