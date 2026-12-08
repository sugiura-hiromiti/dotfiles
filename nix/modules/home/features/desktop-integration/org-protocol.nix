{
  lib,
  config,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.desktopIntegration;
in
implementFeature {
  inherit config;
  name = "desktopIntegration";
  options = {
    dotfiles = {
      features = {
        desktopIntegration = {
          orgProtocol = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Whether to open org-protocol URLs with emacsclient. This requests Emacs. MIME defaults are controlled by mimeApps.";
            };
            emacsPackage = lib.mkOption {
              type = lib.types.package;
              default = config.programs.emacs.finalPackage;
              defaultText = lib.literalExpression "config.programs.emacs.finalPackage";
              description = "Emacs package that provides emacsclient for org-protocol.";
            };
          };
        };
      };
    };
  };
  implementation = lib.mkIf cfg.orgProtocol.enable {
    dotfiles.programs.emacs.requestedBy.desktopIntegration =
      "dotfiles.features.desktopIntegration.orgProtocol.enable opens org-protocol URLs with emacsclient";
    xdg = {
      desktopEntries.org-protocol = {
        name = "org-protocol";
        comment = "handle org-protocol:// urls with emacsclient";
        exec = "${cfg.orgProtocol.emacsPackage}/bin/emacsclient -n -r -- %u";
        terminal = false;
        type = "Application";
        categories = [ "Utility" ];
        mimeType = [ "x-scheme-handler/org-protocol" ];
      };
    };
  };
}
