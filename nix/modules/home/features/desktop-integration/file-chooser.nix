{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.desktopIntegration;
  inherit (cfg.fileChooser) provider;
  # The interface requests the terminal Feature for termfilechooser.
  terminal = config.dotfiles.base.providers.terminal.${config.dotfiles.features.terminal.selected};
in
implementFeature {
  inherit config;
  name = "desktopIntegration";
  options.dotfiles.features.desktopIntegration.fileChooser.selected = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    readOnly = true;
    description = "Effective FileChooser Portal Provider: provider while desktop integration is active, otherwise null.";
  };
  # It is null, not undefined, while desktop integration is not active.
  always.dotfiles.features.desktopIntegration.fileChooser.selected =
    if cfg.active then provider else null;
  implementation = lib.mkMerge [
    (lib.mkIf (provider != null) {
      dotfiles.base.session.portals."org.freedesktop.impl.portal.FileChooser" = provider;
    })

    (lib.mkIf (provider == "termfilechooser") {
      dotfiles.programs = {
        termfilechooser = {
          requestedBy.desktopIntegration = "dotfiles.features.desktopIntegration.fileChooser.provider selects it";
          fileManager.package = lib.mkDefault config.dotfiles.programs.yazi.package;
          terminal = {
            package = lib.mkDefault terminal.package;
            command = lib.mkDefault (
              terminal.mkCommand {
                wait = true;
                withCommand = true;
              }
            );
          };
        };
        yazi.requestedBy.desktopIntegration = ''dotfiles.features.desktopIntegration.fileChooser.provider = "termfilechooser" chooses files with Yazi'';
      };
    })
  ];
}
