# audio plugin 集の LSP Plugins。
{
  layers.programs.lsp-plugins.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.lsp-plugins.active {
        home.packages = [ pkgs.lsp-plugins ];
      };
    };
}
