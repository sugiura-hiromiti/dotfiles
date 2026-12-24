{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.desktopIntegration;
  inherit (cfg.browser) provider;
in
implementFeature {
  inherit config;
  name = "desktopIntegration";
  options.dotfiles.features.desktopIntegration.browser.selected = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    readOnly = true;
    description = "Effective Browser: provider while desktop integration is active, otherwise null.";
  };
  # It is null, not undefined, while desktop integration is not active.
  always.dotfiles.features.desktopIntegration.browser.selected =
    if cfg.active then provider else null;
  implementation = lib.mkIf (provider != null) {
    dotfiles = {
      programs.${provider}.requestedBy.desktopIntegration =
        "dotfiles.features.desktopIntegration.browser.provider selects it";
      # The session starts the selected Browser. A Host turns off only this
      # with dotfiles.base.session.startup.browser.enable = false.
      base.session.startup.browser.command = lib.mkDefault [
        "sh"
        "-lc"
        config.dotfiles.base.providers.browser.${provider}.command
      ];
    };
  };
}
