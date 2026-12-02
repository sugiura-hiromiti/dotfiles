{ lib, ... }:
let
  # Each item stands alone, so a Host turns off one contribution with
  # enable = false and keeps the rest.
  item =
    options:
    lib.types.submodule {
      options = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether the session receives this item.";
        };
      }
      // options;
    };
  command = lib.mkOption {
    type = lib.types.nonEmptyListOf lib.types.str;
    description = "Program and its arguments, run without a shell.";
  };
in
{
  # dotfiles.session collects what Features contribute to the GUI session. It is
  # not a Feature: contributors add named items, and the session Program (Niri)
  # draws the enabled ones in name order without knowing who added them.
  # Contributors define each field with lib.mkDefault, so a Host replaces a field
  # at normal priority; command is a list and would otherwise be concatenated.
  options.dotfiles.session = {
    startup = lib.mkOption {
      type = lib.types.attrsOf (item {
        inherit command;
      });
      default = { };
      description = "Programs the GUI session starts.";
    };

    binds = lib.mkOption {
      type = lib.types.attrsOf (item {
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
      });
      default = { };
      description = "Keys the GUI session binds to commands. One key takes at most one enabled item.";
    };

    windowRules = lib.mkOption {
      type = lib.types.attrsOf (item {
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
      });
      default = { };
      description = ''
        Window rules of the GUI session. Niri applies later rules over earlier
        ones, so the item name also orders rules that match the same window.
      '';
    };
  };
}
