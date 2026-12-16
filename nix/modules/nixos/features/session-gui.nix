{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.sessionGui;
  # The Program of the selected session.
  inherit (config.dotfiles.programs.${cfg.session}) session;
in
implementFeature {
  inherit config;
  name = "sessionGui";
  imports = [ ../../shared/features/session-gui.nix ];

  options.dotfiles.features.sessionGui.greeter = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether this feature requests a login greeter for the selected session.";
    };

    # The greeter that no Host selects is kept on purpose, like the Providers in
    # nix/modules/home/base/providers.nix.
    backend = lib.mkOption {
      type = lib.types.enum [
        "tuigreet"
        "noctalia"
      ];
      default = "noctalia";
      description = "Greeter implementation for the selected session.";
    };
  };

  implementation = lib.mkMerge [
    {
      dotfiles.programs.${cfg.session}.requestedBy.sessionGui =
        "dotfiles.features.sessionGui.session selects it";
    }

    (lib.mkIf (cfg.greeter.enable && cfg.greeter.backend == "tuigreet") {
      dotfiles.programs.tuigreet = {
        requestedBy.sessionGui = "dotfiles.features.sessionGui.greeter.backend selects it";
        sessionCommand = lib.mkDefault session.command;
      };
    })

    (lib.mkIf (cfg.greeter.enable && cfg.greeter.backend == "noctalia") {
      dotfiles.programs.noctalia-greeter = {
        requestedBy.sessionGui = "dotfiles.features.sessionGui.greeter.backend selects it";
        defaultSession = lib.mkDefault session.desktopName;
      };
    })
  ];
}
