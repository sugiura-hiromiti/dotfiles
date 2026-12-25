# kitty, the terminal emulator, with its quick access terminal. It is a
# terminal Provider whether or not it is selected.
{
  layers.programs.kitty.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      kitty = lib.getExe config.dotfiles.base.providers.terminal.kitty.package;
    in
    {
      config = lib.mkMerge [
        {
          dotfiles.base.providers = {
            # TODO: has_hotkey_window(仮称)optionを追加してiterm2のfloating terminalに相当する機能を実現できるterminalに対してはniri integrationも含めて機能を提供できるようにする
            terminal = {
              kitty = {
                package = pkgs.kitty;
                appId = "kitty";
                desktopId = "kitty.desktop";
                mkCommand =
                  {
                    appId ? null,
                    ...
                  }:
                  lib.escapeShellArgs (
                    [ kitty ]
                    ++ lib.optionals (appId != null) [
                      "--app-id"
                      appId
                    ]
                  );
              };
            };
          };
        }
        (lib.mkIf config.dotfiles.programs.kitty.active {
          # Set here because Darwin does not enable the integrations automatically.
          catppuccin = {
            kitty = {
              enable = true;
            };
          };
          programs = {
            kitty = {
              # The package of the Provider entry, which the session runs.
              inherit (config.dotfiles.base.providers.terminal.kitty) package;
              enable = true;
              settings = {
                enabled_layouts = "grid";
                font_size = 12;
                hide_window_decorations = true;
                text_composition_strategy = "1 100";
                background_opacity = 0.83;
                font_family = "family='PlemolJP Console NF' postscript_name=PlemolJPConsoleNF-ExtraLight";
                bold_font = "family='PlemolJP Console NF' postscript_name=PlemolJPConsoleNF-Light";
                italic_font = "family='PlemolJP Console NF' postscript_name=PlemolJPConsoleNF-ExtraLightItalic";
                bold_italic_font = "family='PlemolJP Console NF' postscript_name=PlemolJPConsoleNF-LightItalic";
                shell_integration = "no-rc";
              };
              quickAccessTerminalConfig = {
                background_opacity = 0.6;
                edge = "center";
                margin_left = 100;
                margin_right = 100;
                margin_top = 100;
                margin_bottom = 100;
                # Always dark, whatever the theme: a light one is hard to read here.
                kitty_conf = "${pkgs.writeText "kitty-quick.conf" ''
                  include ${config.xdg.configHome}/kitty/kitty.conf
                  include ${pkgs.kitty-themes}/share/kitty-themes/themes/Catppuccin-Mocha.conf
                ''}";
              };
            };
          };
        })
      ];
    };
}
