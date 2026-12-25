# WezTerm, the terminal emulator, with its configuration (`config/`). It is a
# terminal Provider whether or not it is selected.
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
      config = lib.mkMerge [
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
        }
        (lib.mkIf config.dotfiles.programs.wezterm.active {
          home.packages = [ config.dotfiles.base.providers.terminal.wezterm.package ];
          xdg = {
            configFile = {
              "wezterm" = {
                source = ./config;
                recursive = true;
              };
            };
          };
        })
      ];
    };
}
