# The Home part installs LSP Plugins from nixpkgs, which builds it for Linux only.
{
  layers.programs.lsp-plugins.interface.platforms = [ "linux" ];
}
