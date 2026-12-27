# Home の部分は、LSP Plugins を nixpkgs から入れる。
# nixpkgs が build するのは、Linux 用だけ。
{
  layers.programs.lsp-plugins.interface.platforms = [ "linux" ];
}
