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
        description = "この Feature が効いている間は `provider`、そうでなければ null。";
      };

      config = lib.mkMerge [
        {
          dotfiles.features.desktop-integration = {
            browser.selected = if cfg.active then provider else null;
            requests = lib.optionalAttrs (provider != null) {
              ${provider} = "dotfiles.features.desktop-integration.browser.provider で選んでいる";
            };
          };
        }

        # Host は、`dotfiles.base.session.startup.browser.enable = false` で、
        # 起動だけを止められる。
        (lib.mkIf (provider != null) {
          dotfiles.base.session.startup.browser.command = lib.mkDefault [
            "sh"
            "-lc"
            config.dotfiles.base.providers.browser.${provider}.command
          ];
        })
      ];
    };
}
