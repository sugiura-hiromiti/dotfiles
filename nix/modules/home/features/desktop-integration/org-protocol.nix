{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.desktopIntegration;
in
implementFeature {
  inherit config;
  name = "desktopIntegration";
  options.dotfiles.features.desktopIntegration.orgProtocol.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Whether to open org-protocol URLs with emacsclient. This requests Emacs. MIME defaults are controlled by mimeApps.";
  };
  implementation = lib.mkIf cfg.orgProtocol.enable {
    dotfiles.programs.emacs = {
      requestedBy.desktopIntegration = "dotfiles.features.desktopIntegration.orgProtocol.enable opens org-protocol URLs with emacsclient";
      orgProtocol.enable = lib.mkDefault true;
    };
  };
}
