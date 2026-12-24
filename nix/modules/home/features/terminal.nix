{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.terminal;
  # The entry of the selected Terminal. The implementation reads it while the
  # Feature is active, when selected names the provider.
  provider = config.dotfiles.base.providers.terminal.${cfg.selected};
in
implementFeature {
  inherit config;
  name = "terminal";
  imports = [ ../../shared/features/terminal.nix ];

  options.dotfiles.features.terminal =
    let
      role = lib.mkOption {
        type = lib.types.submodule {
          options.appId = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
          };
        };
        readOnly = true;
      };
    in
    {
      selected = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        readOnly = true;
        description = "Effective Terminal: provider while the Feature is active, otherwise null.";
      };
      role = {
        tiled = role;
        floating = role;
      };
    };

  # It is null, not undefined, while the Feature is not active.
  always.dotfiles.features.terminal.selected = if cfg.active then cfg.provider else null;

  implementation = {
    dotfiles = {
      programs = {
        ${cfg.provider}.requestedBy.terminal = "dotfiles.features.terminal.provider selects it";
        # GIO opens desktop entries with Terminal=true, such as Yazi's, in the
        # selected Terminal. A text console has no such entries, and the
        # Program is not active there.
        terminal-exec = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
          requestedBy.terminal = "desktop entries with Terminal=true open in dotfiles.features.terminal.provider";
          desktopIds = [ provider.desktopId ];
        };
      };
      features = {
        terminal = {
          role = {
            tiled = {
              appId = "dotfiles.terminal.tiled";
            };
            floating = {
              inherit (provider) appId;
            };
          };
        };
      };
      # The session opens a tiled Terminal at startup and on Mod+T, and floats
      # the windows of the floating role. Every field is a default, so a Host
      # replaces one field or turns one item off and keeps the rest.
      base.session =
        let
          command = lib.mkDefault [
            "sh"
            "-lc"
            (provider.mkCommand { inherit (cfg.role.tiled) appId; })
          ];
        in
        {
          startup.terminal = { inherit command; };
          binds.terminal = {
            key = lib.mkDefault "Mod+T";
            title = lib.mkDefault "Open a Terminal";
            inherit command;
          };
          windowRules.terminal-floating = {
            appId = lib.mkDefault cfg.role.floating.appId;
            floating = lib.mkDefault true;
            width = lib.mkDefault 0.8;
            height = lib.mkDefault 0.6;
          };
        };
    };
    home = {
      packages = [ provider.package ];
    };
  };
}
