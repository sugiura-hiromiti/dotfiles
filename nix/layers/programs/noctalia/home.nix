# Wayland の shell の Noctalia。bar と、launcher と、通知と、壁紙を
# 受け持つ。
{ config, ... }:
let
  inherit (config.library.settings) defaults;
  inherit (config.library) tables;
in
{
  layers.programs.noctalia.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.noctalia;
      buttons = tables.enabled config.dotfiles.base.session.barButtons;
      avatarPath = cfg.settings.shell.avatar_path;
      syncAvatar = pkgs.writeShellApplication {
        name = "noctalia-sync-avatar";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.imagemagick
          pkgs.jq
          pkgs.systemd
        ];
        text = ''
          # AccountsService は、greeter が読める所に画像を写す。1 MiB より
          # 大きい画像は受け付けない。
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
    in
    {
      options.dotfiles.programs.noctalia = {
        settings = lib.mkOption {
          # 上流の option の型のうち、attribute set の形。
          inherit (pkgs.formats.toml { }) type;
          default = { };
          description = "Noctalia の設定。この Program の既定値に、key ごとに重ねる。";
        };

        package = lib.mkOption {
          type = lib.types.nullOr lib.types.package;
          default = null;
          description = "Noctalia の package。null なら、上流の module の既定のもの。";
        };

        ddc.enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "画面の明るさを、ddcutil を使って DDC で変えられるようにするかどうか。";
        };
      };

      config = {
        dotfiles.programs.noctalia.settings = defaults {
          shell = {
            greeter_sync = {
              auto_sync = true;
            };
            avatar_path = "${config.dotfiles.base.paths.mediaDirectory}/avatar.png";
            launcher = {
              show_app_actions = true;
              width = 1000;
              search_position = "top";
              default_view = "all";
              show_settings_button = false;
              show_session_button = false;
              show_app_origin_indicator = true;
              providers = {
                session = {
                  global = true;
                };
                wallpaper = {
                  global = true;
                };
                windows = {
                  global = false;
                };
                emoji = {
                  global = false;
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

              # bar の入れ物は、透明にする。
              background_opacity = 0.0;
              border_width = 0.0;
              shadow = false;
              layer = "overlay";
              font_weight = 200;

              # widget の 1 つずつに、不透明な背景を付ける。
              capsule = true;
              capsule_thickness = 0.8;
              capsule_radius = 6;

              margin_edge = 0;
              margin_ends = 0;
              widget_spacing = 5;
              thickness = 25;

              auto_hide = false;
              smart_auto_hide = true;
              reserve_space = false;
              start = [
                "launcher"
                "workspaces"
              ]
              ++ lib.attrNames buttons;
              center = [
              ];
              end = [
                "keyboard_layout"
                # "caffeine"
                "network"
                "bluetooth"
                "volume"
                # "nightlight"
              ]
              ++ lib.optionals cfg.ddc.enable [
                "brightness"
              ]
              ++ [
                "battery"
                "notification"
                "clock"
                "privacy"
              ];
            };
          };

          widget =
            lib.mapAttrs (_: button: {
              type = "custom_button";
              inherit (button) glyph tooltip;
              actions.left = "exec ${lib.escapeShellArgs button.command}";
            }) buttons
            // {
              clock = {
                format = "{:%-m/%-d %a %H:%M}";
              };

              keyboard_layout = {
                hide_when_single_layout = true;
              };
              network = {
                show_label = false;
                peek = true;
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
            mode = config.dotfiles.base.identity.runtime.theme;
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
            directory = "${config.dotfiles.base.paths.wallpaperDirectory}/";
            automation = {
              enabled = true;
              interval_seconds = 60;
              order = "random";
              recursive = true;
            };
          };

          calendar = {
            enabled = true;
            # 最小は 5。
            refresh_minutes = 5;
            account.my_google = {
              type = "google";
              name = "google";
            };
          };
        };

        programs.noctalia = {
          enable = true;
          inherit (cfg) settings;
        }
        // lib.optionalAttrs (cfg.package != null) {
          inherit (cfg) package;
        };

        home.packages = lib.optional cfg.ddc.enable pkgs.ddcutil;

        # Noctalia が avatar を AccountsService に渡すのは、UI で選んだとき
        # だけで、設定の shell.avatar_path は渡さない。
        systemd.user = {
          services.noctalia-avatar-sync = {
            Unit = {
              Description = "Noctalia の avatar を AccountsService に渡す";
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
              Description = "Noctalia の avatar の変更を見張る";
              PartOf = [ "graphical-session.target" ];
            };
            Path.PathChanged = avatarPath;
            Install.WantedBy = [ "graphical-session.target" ];
          };
        };
      };
    };
}
