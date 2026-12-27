# desktop-integration の browser。session が起動する。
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
            # desktop-integration が効いていない間は、未定義ではなく
            # null にする。
            browser.selected = if cfg.active then provider else null;
            requests = lib.optionalAttrs (provider != null) {
              ${provider} = "dotfiles.features.desktop-integration.browser.provider selects it";
            };
          };
        }

        # session は、選ばれた browser を起動する。
        # Host は、`dotfiles.base.session.startup.browser.enable = false` で、
        # これだけを止められる。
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
