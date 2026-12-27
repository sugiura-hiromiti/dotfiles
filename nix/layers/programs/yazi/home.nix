# terminal の file manager の Yazi と、その plugin と、設定（`config/`）。
# Linux では、directory の handler として登録する。
{
  layers.programs.yazi.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.dotfiles.programs.yazi.package = lib.mkOption {
        type = lib.types.package;
        default = config.programs.yazi.package;
        defaultText = lib.literalExpression "config.programs.yazi.package";
        readOnly = true;
        description = "The installed Yazi package.";
      };

      config = lib.mkMerge [
        {
          # desktop entry が Terminal=true なので、xdg-terminal-exec を
          # 通して、terminal の中で開く。
          dotfiles.base.providers.handler.yazi.linux = {
            desktopId = "yazi.desktop";
            mimeTypes.directory = [
              "inode/directory"
              "text/uri-list"
            ];
          };
        }
        (lib.mkIf config.dotfiles.programs.yazi.active {
          programs.yazi = {
            enable = true;
            enableNushellIntegration = true;
            plugins = with pkgs.yaziPlugins; {
              inherit git;
              inherit chmod;
              inherit yatline;
            };
            settings = builtins.fromTOML (builtins.readFile ./config/yazi.toml);
            keymap = builtins.fromTOML (builtins.readFile ./config/keymap.toml);
            initLua = ./config/init.lua;
          };
        })
      ];
    };
}
