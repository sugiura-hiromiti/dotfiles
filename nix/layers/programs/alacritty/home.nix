# Alacritty, the terminal emulator, with the configuration of the repository
# (`config/`). It is a terminal Provider, whether or not it is selected.
{
  layers.programs.alacritty.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      alacritty = lib.getExe config.dotfiles.base.providers.terminal.alacritty.package;
    in
    {
      config = lib.mkMerge [
        {
          dotfiles.base.providers = {
            terminal = {
              alacritty = {
                package = pkgs.alacritty;
                appId = "Alacritty";
                desktopId = "Alacritty.desktop";
                mkCommand =
                  {
                    appId ? null,
                    withCommand ? false,
                    ...
                  }:
                  lib.escapeShellArgs (
                    [ alacritty ]
                    ++ lib.optionals (appId != null) [
                      "--class"
                      appId
                    ]
                    ++ lib.optional withCommand "-e"
                  );
              };
            };
          };
        }
        (lib.mkIf config.dotfiles.programs.alacritty.active {
          home.packages = [ config.dotfiles.base.providers.terminal.alacritty.package ];
          xdg.configFile."alacritty" = {
            source = ./config;
            recursive = true;
          };
        })
      ];
    };
}
