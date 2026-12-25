# The Feature desktop-integration: desktop integration. A Host selects its
# Browser and its FileChooser Portal Provider in every configuration; the
# FileChooser requests session-gui, and termfilechooser also terminal. The
# files of `home/` hold the Browser, the FileChooser and the Org Protocol of
# Home; NixOS keeps the profiles of Glide.
{
  layers.features.desktop-integration.common =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.features.desktop-integration;
    in
    {
      options.dotfiles.features.desktop-integration = {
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
            session-gui, whose session names the selection file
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

      config.dotfiles.features.desktop-integration.requests = {
        session-gui =
          lib.mkIf (cfg.fileChooser.provider != null)
            "dotfiles.features.desktop-integration.fileChooser.provider is selected in the session's portal configuration";
        terminal =
          lib.mkIf (cfg.fileChooser.provider == "termfilechooser")
            "dotfiles.features.desktop-integration.fileChooser.provider = termfilechooser opens Yazi in the Terminal";
      };
    };
}
