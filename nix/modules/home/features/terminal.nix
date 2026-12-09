{
  config,
  lib,
  ...
}:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.terminal;
  selected = config.dotfiles.terminalProviders.${cfg.provider} or null;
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
      provider = lib.mkOption {
        type = lib.types.str;
        description = "terminal provider to use";
      };
      selected = lib.mkOption {
        type = lib.types.raw;
        readOnly = true;
        description = "The entry of dotfiles.terminalProviders that provider names.";
      };
      role = {
        tiled = role;
        floating = role;
      };
    };

  implementation = {
    assertions = [
      {
        assertion = selected != null;
        message = "unknown terminal provider: ${cfg.provider}";
      }
    ];
    dotfiles = {
      programs.${cfg.provider}.requestedBy.terminal = "dotfiles.features.terminal.provider selects it";
      features = {
        terminal = {
          inherit selected;
          role = {
            tiled = {
              appId = "dotfiles.terminal.tiled";
            };
            floating = {
              inherit (selected) appId;
            };
          };
        };
      };
      # The session opens a tiled Terminal at startup and on Mod+T, and floats
      # the windows of the floating role. Every field is a default, so a Host
      # replaces one field or turns one item off and keeps the rest.
      session =
        let
          command = lib.mkDefault [
            "sh"
            "-lc"
            (selected.mkCommand { inherit (cfg.role.tiled) appId; })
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
      packages = [ selected.package ];
    };
  };
}
