# terminal の file manager の Yazi。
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
        description = "入れた Yazi の package。";
      };

      config = {
        # desktop entry は Terminal=true で、xdg-terminal-exec が、
        # terminal の中で開く。
        dotfiles.base.providers.handler.yazi.linux = {
          desktopId = "yazi.desktop";
          mimeTypes.directory = [
            "inode/directory"
            "text/uri-list"
          ];
        };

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
      };
    };
}
