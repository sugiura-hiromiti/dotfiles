# The Neovim configuration of the repository (`config/`), with the packages its
# plugins need.
{
  layers.programs.nvim.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.programs.nvim;
    in
    {
      options.dotfiles.programs.nvim.package = lib.mkOption {
        type = lib.types.package;
        default = pkgs.neovim;
        defaultText = lib.literalExpression "pkgs.neovim";
        description = "The Neovim package to install.";
      };

      config = lib.mkMerge [
        {
          dotfiles.programs.nvim.requests.cc =
            "nvim-treesitter builds the parsers that it installs, and LuaSnip builds jsregexp, with the C compiler";
        }

        (lib.mkIf config.dotfiles.programs.nvim.active {
          home = {
            packages = [
              cfg.package
              pkgs.tree-sitter
              # pluginの依存たち
              pkgs.gnumake
            ];
            sessionVariables = {
              LIBSQLITE = "${pkgs.sqlite.out}/lib/${
                if pkgs.stdenv.hostPlatform.isDarwin then "libsqlite3.dylib" else "libsqlite3.so"
              }";
            };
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
        })
      ];
    };
}
