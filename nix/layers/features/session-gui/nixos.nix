# The NixOS part of session-gui: the session, and the greeter that starts it.
{
  layers.features.session-gui.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.session-gui;
      # The Program of the selected session.
      inherit (config.dotfiles.programs.${cfg.session}) session;
      greeter = backend: cfg.greeter.enable && cfg.greeter.backend == backend;
    in
    {
      options.dotfiles.features.session-gui.greeter = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether this feature requests a login greeter for the selected session.";
        };

        # The greeter that no Host selects is kept on purpose, like the Providers in
        # nix/layers/base/providers/home.nix.
        backend = lib.mkOption {
          type = lib.types.enum [
            "tuigreet"
            "noctalia"
          ];
          default = "noctalia";
          description = "Greeter implementation for the selected session.";
        };
      };

      config = lib.mkMerge [
        {
          dotfiles.features.session-gui.requests = {
            ${cfg.session} = "dotfiles.features.session-gui.session selects it";
            tuigreet = lib.mkIf (greeter "tuigreet") "dotfiles.features.session-gui.greeter.backend selects it";
            noctalia-greeter = lib.mkIf (greeter "noctalia") "dotfiles.features.session-gui.greeter.backend selects it";
          };
        }

        (lib.mkIf (cfg.active && greeter "tuigreet") {
          dotfiles.programs.tuigreet.sessionCommand = lib.mkDefault session.command;
        })

        (lib.mkIf (cfg.active && greeter "noctalia") {
          dotfiles.programs.noctalia-greeter.defaultSession = lib.mkDefault session.desktopName;
        })
      ];
    };
}
