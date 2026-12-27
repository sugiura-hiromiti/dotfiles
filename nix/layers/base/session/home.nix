# `dotfiles.base.session` は、Feature が GUI の session に足すものを集める。
# これ自体は Feature ではない。足す側は名前の付いた項目を加え、
# 1 つの Program が、誰が加えたかを知らずに、有効な項目を名前の順に使う。
# session を描くのは Niri で、bar は Noctalia。
# 足す側は、どの欄も `lib.mkDefault` で書く。だから、Host は、普通の優先度で
# 欄を置き換えられる。`command` は list なので、そうしないと、
# つながってしまう。
{ config, ... }:
let
  inherit (config.library.tables) tableOf uniqueField;
in
{
  layers.base.session.home =
    { config, lib, ... }:
    let
      command = lib.mkOption {
        type = lib.types.nonEmptyListOf lib.types.str;
        description = "Program and its arguments, run without a shell.";
      };
    in
    {
      options.dotfiles.base.session = {
        barButtons = lib.mkOption {
          type = tableOf {
            glyph = lib.mkOption {
              type = lib.types.str;
              description = "Name of the icon in the bar's icon set.";
            };
            tooltip = lib.mkOption {
              type = lib.types.str;
              description = "Text shown while the pointer is over the button.";
            };
            inherit command;
          };
          default = { };
          description = "Buttons of the session's bar, each of which runs a command.";
        };

        portals = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = { };
          example."org.freedesktop.impl.portal.FileChooser" = "termfilechooser";
          description = ''
            The Portal Provider (dotfiles.base.providers.portal) that the GUI session
            prefers for each portal interface.
          '';
        };

        startup = lib.mkOption {
          type = tableOf { inherit command; };
          default = { };
          description = "Programs the GUI session starts.";
        };

        binds = lib.mkOption {
          type = tableOf {
            key = lib.mkOption {
              type = lib.types.str;
              description = "Key in Niri's notation, such as Mod+T.";
            };
            inherit command;
            title = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Title in the hotkey overlay; null keeps the session's default.";
            };
            repeat = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Whether holding the key repeats the command.";
            };
            allowWhenLocked = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Whether the key works while the session is locked.";
            };
          };
          default = { };
          description = "Keys the GUI session binds to commands. One key takes at most one enabled item.";
        };

        windowRules = lib.mkOption {
          type = tableOf {
            appId = lib.mkOption {
              type = lib.types.str;
              description = "Application ID the rule matches exactly.";
            };
            floating = lib.mkOption {
              type = lib.types.nullOr lib.types.bool;
              default = null;
              description = "Whether matching windows open floating; null leaves it to the session.";
            };
            width = lib.mkOption {
              type = lib.types.nullOr lib.types.float;
              default = null;
              description = "Default width as a proportion of the output; null leaves it to the session.";
            };
            height = lib.mkOption {
              type = lib.types.nullOr lib.types.float;
              default = null;
              description = "Default height as a proportion of the output; null leaves it to the session.";
            };
          };
          default = { };
          description = ''
            Window rules of the GUI session. Niri applies later rules over earlier
            ones, so the item name also orders rules that match the same window.
          '';
        };
      };

      # 1 つの key に 2 つ割り当てると、Niri は設定の全体を拒む。
      config.assertions = [
        (uniqueField {
          path = "dotfiles.base.session.binds";
          field = "key";
          table = config.dotfiles.base.session.binds;
        })
      ];
    };
}
