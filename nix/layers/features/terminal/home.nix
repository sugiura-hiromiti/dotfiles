# The Feature terminal: the terminal emulator. It requests the selected
# Terminal, which the session opens at startup and on Mod+T, and floats the
# windows of its floating role. On Linux, desktop entries with Terminal=true
# open in it through terminal-exec.
{
  layers.features.terminal.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.features.terminal;
      # The entry of the selected Terminal. The modules read it while the
      # Feature is active, when selected names the provider.
      provider = config.dotfiles.base.providers.terminal.${cfg.selected};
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
      options.dotfiles.features.terminal = {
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

      config = lib.mkMerge [
        {
          dotfiles.features.terminal = {
            # It is null, not undefined, while the Feature is not active.
            selected = if cfg.active then cfg.provider else null;
            requests = {
              ${cfg.provider} = "dotfiles.features.terminal.provider selects it";
              # GIO opens desktop entries with Terminal=true, such as Yazi's, in
              # the selected Terminal. A text console has no such entries, and
              # the Program is not active there.
              terminal-exec = lib.mkIf pkgs.stdenv.hostPlatform.isLinux "desktop entries with Terminal=true open in dotfiles.features.terminal.provider";
            };
          };
        }

        (lib.mkIf cfg.active {
          dotfiles = {
            programs.terminal-exec.desktopIds = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [
              provider.desktopId
            ];
            features.terminal.role = {
              tiled.appId = "dotfiles.terminal.tiled";
              floating = { inherit (provider) appId; };
            };
            # The session opens a tiled Terminal at startup and on Mod+T, and
            # floats the windows of the floating role. Every field is a
            # default, so a Host replaces one field or turns one item off and
            # keeps the rest.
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
        })
      ];
    };
}
