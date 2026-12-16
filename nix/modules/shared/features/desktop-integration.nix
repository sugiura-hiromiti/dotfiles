{ lib, pkgs, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
in
{
  imports = [
    # The Features that it requests.
    ./session-gui.nix
    ./terminal.nix
    (mkFeature {
      name = "desktopIntegration";
      description = "desktop integration";
      gui = true;
      options = {
        browser.provider = lib.mkOption {
          type = lib.types.nullOr (
            lib.types.enum [
              "firefox"
              "glide"
              "qutebrowser"
            ]
          );
          default = null;
          description = "Browser that desktop integration selects; null selects none.";
        };
        fileChooser.provider = lib.mkOption {
          type = lib.types.nullOr (
            lib.types.enum (lib.optional pkgs.stdenv.hostPlatform.isLinux "termfilechooser")
          );
          default = null;
          description = ''
            FileChooser Portal Provider that Home registers and selects. null
            leaves the FileChooser to the OS or session and adds no chooser
            registration, wrapper or selection key, and it is the only value
            on Darwin, which has no XDG portals. A Provider requests
            sessionGui, whose session names the selection file
            $XDG_CONFIG_HOME/xdg-desktop-portal/<session>-portals.conf, and
            termfilechooser also requests terminal.

            A Home embedded in NixOS uses the system portal service. A
            standalone Home relies on the host for the xdg-desktop-portal
            service, the systemd user and D-Bus startup, the standard
            backends, and an xdg-desktop-portal that searches the user data
            directory for .portal files (1.22.1 does). If XDG_DATA_HOME is
            not the default, give the systemd user environment the same value.
          '';
        };
      };
      requests =
        { fileChooser, ... }:
        {
          sessionGui =
            lib.mkIf (fileChooser.provider != null)
              "dotfiles.features.desktopIntegration.fileChooser.provider is selected in the session's portal configuration";
          terminal =
            lib.mkIf (fileChooser.provider == "termfilechooser")
              "dotfiles.features.desktopIntegration.fileChooser.provider = termfilechooser opens Yazi in the Terminal";
        };
    })
  ];
}
