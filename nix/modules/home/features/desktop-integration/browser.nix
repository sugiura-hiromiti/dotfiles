{ config, lib, ... }:
let
  cfg = config.dotfiles.features.desktopIntegration;
  inherit (cfg.browser) selected;
in
{
  options.dotfiles.features.desktopIntegration.browser.selected = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    readOnly = true;
    description = "Effective Browser: provider while desktop integration is active, otherwise null.";
  };

  config = lib.mkMerge [
    {
      dotfiles.features.desktopIntegration.browser.selected =
        if cfg.active then cfg.browser.provider else null;
    }
    (lib.mkIf (selected != null) {
      dotfiles = {
        programs.${selected}.requestedBy.desktopIntegration =
          "dotfiles.features.desktopIntegration.browser.provider selects it";
        # The session starts the selected Browser. A Host turns off only this
        # with dotfiles.session.startup.browser.enable = false.
        session.startup.browser.command = lib.mkDefault [
          "sh"
          "-lc"
          config.dotfiles.browserProviders.${selected}.command
        ];
      };
    })
  ];
}
