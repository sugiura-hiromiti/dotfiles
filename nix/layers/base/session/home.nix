# dotfiles.base.session collects what Features contribute to the GUI session.
# It is not a Feature: contributors add named items, and one Program uses the
# enabled ones in name order without knowing who added them. Niri draws the
# session, and Noctalia the bar.
# Contributors define each field with lib.mkDefault, so a Host replaces a field
# at normal priority; command is a list and would otherwise be concatenated.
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

      # Niri rejects the whole configuration when one key is bound twice.
      config.assertions = [
        (uniqueField {
          path = "dotfiles.base.session.binds";
          field = "key";
          table = config.dotfiles.base.session.binds;
        })
      ];
    };
}
