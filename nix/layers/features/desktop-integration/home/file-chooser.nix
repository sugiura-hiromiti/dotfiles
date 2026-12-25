# The FileChooser of desktop-integration: the portal configuration of the
# session selects its Provider, and termfilechooser chooses files with Yazi
# in the Terminal.
{
  layers.features.desktop-integration.home =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.features.desktop-integration;
      inherit (cfg.fileChooser) provider;
      # The common part requests the Feature terminal for termfilechooser.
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
            # It is null, not undefined, while desktop integration is not active.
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
