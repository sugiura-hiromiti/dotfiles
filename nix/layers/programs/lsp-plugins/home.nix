# LSP Plugins, the collection of audio plugins.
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
