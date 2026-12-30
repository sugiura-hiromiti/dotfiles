{
  layers.features.session-gui.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.session-gui;
      inherit (config.dotfiles.programs.${cfg.session}) session;
      greeter = backend: cfg.greeter.enable && cfg.greeter.backend == backend;
    in
    {
      options.dotfiles.features.session-gui.greeter = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "login の greeter を要求するかどうか。";
        };

        # どの Host も選んでいない greeter も、消さない。Provider と同じ
        # （`nix/layers/base/providers/home.nix`）。
        backend = lib.mkOption {
          type = lib.types.enum [
            "tuigreet"
            "noctalia"
          ];
          default = "noctalia";
          description = "使う greeter。";
        };
      };

      config = lib.mkMerge [
        {
          dotfiles.features.session-gui.requests = {
            ${cfg.session} = "dotfiles.features.session-gui.session で選んでいる";
            tuigreet = lib.mkIf (greeter "tuigreet") "dotfiles.features.session-gui.greeter.backend で選んでいる";
            noctalia-greeter = lib.mkIf (greeter "noctalia") "dotfiles.features.session-gui.greeter.backend で選んでいる";
          };
        }

        (lib.mkIf (greeter "tuigreet") {
          dotfiles.programs.tuigreet.sessionCommand = lib.mkDefault session.command;
        })

        (lib.mkIf (greeter "noctalia") {
          dotfiles.programs.noctalia-greeter.defaultSession = lib.mkDefault session.desktopName;
        })
      ];
    };
}
