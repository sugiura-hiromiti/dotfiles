# terminal emulator の WezTerm と、その設定（`config/`）。terminal の
# Provider として登録する。
{
  layers.programs.wezterm.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      wezterm = lib.getExe config.dotfiles.base.providers.terminal.wezterm.package;
    in
    {
      dotfiles.base.providers = {
        terminal = {
          wezterm = {
            package = pkgs.wezterm;
            appId = "org.wezfurlong.wezterm";
            desktopId = "org.wezfurlong.wezterm.desktop";
            mkCommand =
              {
                appId ? null,
                wait ? false,
                ...
              }:
              lib.escapeShellArgs (
                [
                  wezterm
                  "start"
                ]
                ++ lib.optional wait "--always-new-process"
                ++ lib.optionals (appId != null) [
                  "--class"
                  appId
                ]
              );
          };
        };
      };

      home.packages = [ config.dotfiles.base.providers.terminal.wezterm.package ];
      xdg = {
        configFile = {
          "wezterm" = {
            source = ./config;
            recursive = true;
          };
        };
      };
    };
}
