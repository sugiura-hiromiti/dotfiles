{
  lib,
  config,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.desktopIntegration;
  inherit (config.dotfiles) programs;
in
implementFeature {
  inherit config;
  name = "desktopIntegration";
  options = {
    dotfiles = {
      features = {
        desktopIntegration = {
          mimeApps = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Whether to configure default XDG MIME applications.";
            };
            defaultApplications = lib.mkOption {
              type = lib.types.attrsOf (lib.types.either lib.types.str (lib.types.listOf lib.types.str));
              default =
                lib.optionalAttrs programs.emacs.active {
                  "text/plain" = "emacsclient.desktop";
                }
                // lib.optionalAttrs cfg.orgProtocol.enable {
                  "x-scheme-handler/org-protocol" = "org-protocol.desktop";
                }
                // {
                  "inode/directory" = "yazi.desktop";
                  "text/uri-list" = "yazi.desktop";
                }
                // lib.optionalAttrs programs.qutebrowser.active {
                  "text/html" = "org.qutebrowser.qutebrowser.desktop";
                  "application/xhtml+xml" = "org.qutebrowser.qutebrowser.desktop";
                  "x-scheme-handler/http" = "org.qutebrowser.qutebrowser.desktop";
                  "x-scheme-handler/https" = "org.qutebrowser.qutebrowser.desktop";
                }
                // lib.optionalAttrs programs.glide.active {
                  "text/html" = "glide.desktop";
                  "application/xhtml+xml" = "glide.desktop";
                  "x-scheme-handler/http" = "glide.desktop";
                  "x-scheme-handler/https" = "glide.desktop";
                };
              description = ''
                MIME default selection policy; referenced handlers are supplied
                by their own program/session configuration, not installed or
                validated here. Automatic directory/URI defaults select Yazi;
                Glide takes precedence over Qutebrowser when both are enabled.
                An explicit value replaces the whole automatic default map.
              '';
            };
          };
        };
      };
    };
  };

  implementation = lib.mkIf cfg.mimeApps.enable {
    dotfiles.mimeApps = { inherit (cfg.mimeApps) defaultApplications; };
  };
}
