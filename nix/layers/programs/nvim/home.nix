# editor の Neovim。
{
  layers.programs.nvim.home =
    { pkgs, ... }:
    {
      dotfiles.programs.nvim.requests.cc =
        "nvim-treesitter が parser を、LuaSnip が jsregexp を、C compiler で build する";

      home = {
        packages = [
          pkgs.neovim
          pkgs.tree-sitter
          # pluginの依存たち
          pkgs.gnumake
        ];
        sessionVariables.LIBSQLITE = "${pkgs.sqlite.out}/lib/${
          if pkgs.stdenv.hostPlatform.isDarwin then "libsqlite3.dylib" else "libsqlite3.so"
        }";
      };
      xdg.configFile = {
        "nvim/init.lua".source = ./config/init.lua;
        "nvim/lua" = {
          source = ./config/lua;
          recursive = true;
        };
        "nvim/after" = {
          source = ./config/after;
          recursive = true;
        };
      };
    };
}
