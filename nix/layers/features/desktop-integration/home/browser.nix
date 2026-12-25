# The Browser of desktop-integration, which the session starts.
{
  layers.features.desktop-integration.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.desktop-integration;
      inherit (cfg.browser) provider;
    in
    {
      options.dotfiles.features.desktop-integration.browser.selected = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        readOnly = true;
        description = "Effective Browser: provider while desktop integration is active, otherwise null.";
      };

      config = lib.mkMerge [
        {
          dotfiles.features.desktop-integration = {
            # It is null, not undefined, while desktop integration is not active.
            browser.selected = if cfg.active then provider else null;
            requests = lib.optionalAttrs (provider != null) {
              ${provider} = "dotfiles.features.desktop-integration.browser.provider selects it";
            };
          };
        }

        # The session starts the selected Browser. A Host turns off only this
        # with dotfiles.base.session.startup.browser.enable = false.
        (lib.mkIf (cfg.active && provider != null) {
          dotfiles.base.session.startup.browser.command = lib.mkDefault [
            "sh"
            "-lc"
            config.dotfiles.base.providers.browser.${provider}.command
          ];
        })
      ];
    };
}
