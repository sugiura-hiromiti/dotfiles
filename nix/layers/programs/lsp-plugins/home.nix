# audio plugin 集の LSP Plugins。
{
  layers.programs.lsp-plugins.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.lsp-plugins ];
    };
}
