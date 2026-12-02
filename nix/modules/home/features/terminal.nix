{
  config,
  lib,
  ...
}:
let
  cfg = config.dotfiles.features.terminal;
in
{
  options =
    let
      terminalProviderModule = lib.types.submodule {
        options = {
          package = lib.mkOption {
            type = lib.types.package;
            description = ''
              Terminal package installed by this feature. mkCommand must derive
              its executable from this provider's final package value.
            '';
          };
          appId = lib.mkOption { type = lib.types.str; };
          mkCommand = lib.mkOption {
            type = lib.types.functionTo lib.types.str;
            description = ''
              Build a shell-escaped command using this provider's final package.
              Accepts appId (window identity, default null), wait (default false),
              and withCommand (default false). When wait is true, the launcher
              must not exit before the terminal's child command finishes; false
              does not require detaching. When withCommand is true, the command
              must accept child program argv appended by the caller. Ordinary
              interactive launches omit child-command-only flags.
              The function type checks the return value, not these semantics;
              providers must satisfy the same command contract.
            '';
          };
        };
      };
      roleOption = lib.types.submodule {
        options = {
          appId = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
          };
        };
      };
    in
    {
      dotfiles = {
        terminalProviders = lib.mkOption {
          type = lib.types.attrsOf terminalProviderModule;
          default = { };
        };
        features = {
          terminal = {
            enable = lib.mkEnableOption "terminal emulator";
            provider = lib.mkOption {
              type = lib.types.str;
              description = "terminal provider to use";
            };
            selected = lib.mkOption {
              type = terminalProviderModule;
              readOnly = true;
            };
            role = {
              tiled = lib.mkOption {
                type = roleOption;
                readOnly = true;
              };
              floating = lib.mkOption {
                type = roleOption;
                readOnly = true;
              };
            };
          };
        };
      };
    };

  config =
    let
      providers = config.dotfiles.terminalProviders;
      selected = providers.${cfg.provider} or null;
    in
    lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = selected != null;
          message = "unknown terminal provider: ${cfg.provider}";
        }
        {
          # The Provider's Program is only requested by default, so a Host's
          # normal-priority false wins and is reported here instead of
          # conflicting with the request.
          assertion = selected == null || config.dotfiles.programs.${cfg.provider}.enable;
          message = ''dotfiles.features.terminal.provider = "${cfg.provider}" requires dotfiles.programs.${cfg.provider}.enable; select another provider or set dotfiles.features.terminal.enable = false.'';
        }
      ];
      dotfiles = {
        programs = lib.setAttrByPath [ cfg.provider "enable" ] (lib.mkDefault true);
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
