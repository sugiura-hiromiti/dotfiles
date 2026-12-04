{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    optionalAttrs
    optionals
    types
    ;
  cfg = config.dotfiles.features.noctaliaShell;
  noctalia = config.programs.noctalia;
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
  avatarPath = noctalia.settings.shell.avatar_path;
  syncAvatar = pkgs.writeShellApplication {
    name = "noctalia-sync-avatar";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.imagemagick
      pkgs.jq
      pkgs.systemd
    ];
    text = ''
      # AccountsService copies this image into its own greeter-readable storage.
      # Resize first: SetIconFile rejects images larger than 1 MiB.
      magick ${lib.escapeShellArg avatarPath} \
        -auto-orient -thumbnail '512x512^' -gravity center -extent 512x512 \
        -strip -depth 8 "$RUNTIME_DIRECTORY/avatar.png"
      user_path=$(busctl --system --json=short call \
        org.freedesktop.Accounts /org/freedesktop/Accounts \
        org.freedesktop.Accounts FindUserById x "$(id -u)" | jq -er '.data[0]')
      busctl --system --allow-interactive-authorization=no call \
        org.freedesktop.Accounts "$user_path" \
        org.freedesktop.Accounts.User SetIconFile s "$RUNTIME_DIRECTORY/avatar.png"
    '';
  };
  settings = {
    shell = {
      greeter_sync = {
        auto_sync = true;
      };
      avatar_path = "${config.dotfiles.paths.mediaDirectory}/avatar.png";
      launcher = {
        show_app_actions = true;
        providers = {
          session = {
            global = true;
          };
          wallpaper = {
            global = true;
          };
          windows = {
            global = true;
          };
          emoji = {
            global = true;
          };
        };
      };
      settings_show_advanced = true;
      clipboard_enabled = true;
      clipboard_auto_paste = "auto";
      panel = {
        transparency_mode = "glass";
        launcher_placement = "floating";
        clipboard_placement = "floating";
        wallpaper_placement = "floating";
        session_placement = "floating";
      };
    };

    backdrop = {
      enabled = true;
      blur_intensity = 0.5;
      tint_intensity = 0.2;
    };

    bar = {
      main = {
        position = "top";

        # transparent bar container
        background_opacity = 0.0;
        border_width = 0.0;
        shadow = false;
        layer = "overlay";
        font_weight = 200;

        # opaque backgrounds around individual widgets
        capsule = true;
        capsule_fill = "surface_variant";

        margin_edge = 0;
        margin_ends = 0;
        widget_spacing = 10;
        thickness = 27;
        scale = 1.2;

        auto_hide = false;
        smart_auto_hide = true;
        reserve_space = false;
        start = [
          "privacy"
          "launcher"
          "taskbar"
          "media"
        ]
        ++ optionals config.dotfiles.features.osk.active [ "osk" ];
        center = [
        ];
        end = [
          "keyboard_layout"
          # "caffeine"
          "battery"
          "network"
          "bluetooth"
          "volume"
          # "nightlight"
        ]
        ++ optionals cfg.ddc.enable [
          "brightness"
        ]
        ++ [
          "notification"
          "clock"
        ];
      };
    };

    widget = {
      osk = {
        type = "custom_button";
        glyph = "keyboard";
        tooltip = "Toggle on-screen keyboard";
        actions = {
          left = "exec osk-toggle";
        };
      };
      clock = {
        format = "{:%-m/%-d %a %H:%M}";
      };

      keyboard_layout = {
        hide_when_single_layout = true;
      };
      network = {
        show_vpn_label = true;
      };
      privacy = {
        hide_inactive = true;
      };
      media = {
        artist_first = true;
        hide_when_no_media = true;
      };
      taskbar = {
        group_by_workspace = true;
        workspace_group_content = "icons";
      };
    };

    theme = {
      mode = config.dotfiles.runtime.theme;
      source = "builtin";
      builtin = "Catppuccin";
    };

    notification = {
      background_opacity = 0.7;
      layer = "overlay";
    };

    audio = {
      enable_sounds = true;
    };

    brightness = {
      enable_ddcutil = cfg.ddc.enable;
    };

    wallpaper = {
      enabled = true;
      directory = "${config.dotfiles.paths.wallpaperDirectory}/";
      automation = {
        enabled = true;
        interval_seconds = 60;
        order = "random";
        recursive = true;
      };
    };

    calendar = {
      enabled = true;
      # minimum amount is 5
      refresh_minutes = 5;
      account.my_google = {
        type = "google";
        name = "google";
      };
    };
  };
in
{
  imports = [ ../../shared/features/noctalia-shell.nix ];

  options.dotfiles.features.noctaliaShell = {
    package = mkOption {
      type = types.nullOr types.package;
      default = null;
      description = "Noctalia package. Null delegates to the upstream Home Manager module default.";
    };

    ddc.enable = mkEnableOption "Noctalia DDC brightness integration";
  };

  config = mkIf cfg.active {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.isLinux;
        message = "dotfiles.features.noctaliaShell is Linux-only.";
      }
    ];

    home.packages = optionals cfg.ddc.enable [
      pkgs.ddcutil
    ];

    programs.noctalia = {
      enable = true;
      inherit settings;
    }
    // optionalAttrs (cfg.package != null) {
      inherit (cfg) package;
    };

    # The session binds the Shell's panels and controls, and starts the Shell
    # unless its upstream systemd service does. Every field is a default, so a
    # Host replaces one field or turns one item off and keeps the rest.
    dotfiles.session = mkIf noctalia.enable {
      startup.noctalia = mkIf (!noctalia.systemd.enable) {
        command = lib.mkDefault [ "noctalia" ];
      };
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

    # Noctalia only updates AccountsService when an avatar is picked in its UI;
    # loading shell.avatar_path from a declarative config does not register it.
    systemd.user = {
      services.noctalia-avatar-sync = {
        Unit = {
          Description = "Register the Noctalia avatar with AccountsService";
          ConditionPathExists = avatarPath;
          After = [ "graphical-session-pre.target" ];
          PartOf = [ "graphical-session.target" ];
        };
        Service = {
          Type = "oneshot";
          RuntimeDirectory = "noctalia-avatar-sync";
          RuntimeDirectoryMode = "0700";
          ExecStart = lib.getExe syncAvatar;
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
      paths.noctalia-avatar-sync = {
        Unit = {
          Description = "Watch for Noctalia avatar changes";
          PartOf = [ "graphical-session.target" ];
        };
        Path.PathChanged = avatarPath;
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };
  };
}
