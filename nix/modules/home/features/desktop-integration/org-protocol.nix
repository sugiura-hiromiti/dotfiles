{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.desktopIntegration;
in
implementFeature {
  inherit config;
  name = "desktopIntegration";
  options.dotfiles.features.desktopIntegration.orgProtocol.enable = lib.mkOption {
    type = lib.types.bool;
    default = pkgs.stdenv.hostPlatform.isLinux;
    defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isLinux";
    description = ''
      Whether to open org-protocol URLs with emacsclient. This requests Emacs,
      and dotfiles.features.fileAssociations makes the entry the default for
      org-protocol URLs. Darwin does not support it, because the entry is an
      XDG desktop entry.
    '';
  };
  implementation = lib.mkIf cfg.orgProtocol.enable {
    dotfiles.programs.emacs = {
      requestedBy.desktopIntegration = "dotfiles.features.desktopIntegration.orgProtocol.enable opens org-protocol URLs with emacsclient";
      orgProtocol.enable = lib.mkDefault true;
    };
  };
}
