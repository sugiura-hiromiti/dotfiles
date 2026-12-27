# desktop-integration の FileChooser。session の portal の設定が、
# その Provider を選ぶ。termfilechooser は、terminal の中の Yazi で file を
# 選ばせる。
{
  layers.features.desktop-integration.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.desktop-integration;
      inherit (cfg.fileChooser) provider;
      # termfilechooser のために Feature の terminal を要求するのは、
      # `common` の部分。
      terminal = config.dotfiles.base.providers.terminal.${config.dotfiles.features.terminal.selected};
    in
    {
      options.dotfiles.features.desktop-integration.fileChooser.selected = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        readOnly = true;
        description = "Effective FileChooser Portal Provider: provider while desktop integration is active, otherwise null.";
      };

      config = lib.mkMerge [
        {
          dotfiles.features.desktop-integration = {
            # desktop-integration が効いていない間は、未定義ではなく
            # null にする。
            fileChooser.selected = if cfg.active then provider else null;
            requests = lib.mkIf (provider == "termfilechooser") {
              termfilechooser = "dotfiles.features.desktop-integration.fileChooser.provider selects it";
              yazi = ''dotfiles.features.desktop-integration.fileChooser.provider = "termfilechooser" chooses files with Yazi'';
            };
          };
        }

        (lib.mkIf (cfg.active && provider != null) {
          dotfiles.base.session.portals."org.freedesktop.impl.portal.FileChooser" = provider;
        })

        (lib.mkIf (cfg.active && provider == "termfilechooser") {
          dotfiles.programs.termfilechooser = {
            fileManager.package = lib.mkDefault config.dotfiles.programs.yazi.package;
            terminal = {
              package = lib.mkDefault terminal.package;
              command = lib.mkDefault (
                terminal.mkCommand {
                  wait = true;
                  withCommand = true;
                }
              );
            };
          };
        })
      ];
    };
}
