# termfilechooser は、terminal の中の Yazi で file を選ばせる。
{
  layers.features.desktop-integration.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.desktop-integration;
      inherit (cfg.fileChooser) provider;
      # Feature の terminal は、`common.nix` で要求している。
      terminal = config.dotfiles.base.providers.terminal.${config.dotfiles.features.terminal.selected};
    in
    {
      options.dotfiles.features.desktop-integration.fileChooser.selected = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        readOnly = true;
        description = "この Feature が効いている間は `provider`、そうでなければ null。";
      };

      config = lib.mkMerge [
        {
          dotfiles.features.desktop-integration = {
            fileChooser.selected = if cfg.active then provider else null;
            requests = lib.mkIf (provider == "termfilechooser") {
              termfilechooser = "dotfiles.features.desktop-integration.fileChooser.provider で選んでいる";
              yazi = "dotfiles.features.desktop-integration.fileChooser.provider = termfilechooser が、file を Yazi で選ばせる";
            };
          };
        }

        (lib.mkIf (provider != null) {
          dotfiles.base.session.portals."org.freedesktop.impl.portal.FileChooser" = provider;
        })

        (lib.mkIf (provider == "termfilechooser") {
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
