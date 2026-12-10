{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementFeature;
  inherit (config.dotfiles.features.desktopIntegration.fileChooser) provider;
  # The interface requests the terminal Feature for termfilechooser.
  terminal = config.dotfiles.features.terminal.selected;
in
implementFeature {
  inherit config;
  name = "desktopIntegration";
  implementation = lib.mkMerge [
    (lib.mkIf (provider != null) {
      dotfiles.session.portals."org.freedesktop.impl.portal.FileChooser" = provider;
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
