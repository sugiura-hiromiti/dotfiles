{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.features.desktopIntegration;
in
{
  imports = [
    ../../shared/features/desktop-integration.nix
    ./desktop-integration/browser.nix
    ./desktop-integration/termfilechooser.nix
    ./desktop-integration/portal.nix
    ./desktop-integration/org-protocol.nix
    ./desktop-integration/mime-apps.nix
  ];
  config = lib.mkIf cfg.active {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.isLinux;
        message = "dotfiles.features.desktopIntegration is Linux-only.";
      }
    ];
  };
}
