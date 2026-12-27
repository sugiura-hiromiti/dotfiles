# terminal emulator の Alacritty と、このリポジトリにある設定（`config/`）。
# 選ばれていなくても、terminal の Provider として登録する。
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
