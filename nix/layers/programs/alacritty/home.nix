# terminal emulator の Alacritty と、このリポジトリにある設定（`config/`）。
# terminal の Provider として登録する。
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

      home.packages = [ config.dotfiles.base.providers.terminal.alacritty.package ];
      xdg.configFile."alacritty" = {
        source = ./config;
        recursive = true;
      };
    };
}
