# session-gui の NixOS の部分。session と、それを起動する greeter。
{
  layers.features.session-gui.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.session-gui;
      # 選ばれた session の Program にあるもの。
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

        # どの Host も選んでいない greeter を残しているのは、意図どおり。
        # Provider と同じ（`nix/layers/base/providers/home.nix`）。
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
