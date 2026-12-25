# Yazi, the terminal file manager, with its plugins and its configuration
# (`config/`). On Linux it is the handler for directories.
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
          # The entry has Terminal=true, so it opens in a Terminal through
          # xdg-terminal-exec.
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
