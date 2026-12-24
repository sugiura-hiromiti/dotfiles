{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.noctaliaShell;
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
implementFeature {
  inherit config;
  name = "noctaliaShell";
  imports = [ ../../shared/features/noctalia-shell.nix ];

  options.dotfiles.features.noctaliaShell = {
    ddc.enable = lib.mkEnableOption "Noctalia DDC brightness integration";
  };

  implementation = {
    home.packages = lib.optionals cfg.ddc.enable [ pkgs.ddcutil ];

    dotfiles = {
      programs.noctalia = {
        requestedBy.noctaliaShell = "noctaliaShell runs Noctalia";
        ddc.enable = lib.mkDefault cfg.ddc.enable;
      };

      # The session starts the Shell and binds its panels and controls. Every
      # field is a default, so a Host replaces one field or turns one item off
      # and keeps the rest.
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
