# nixpkgs が build するのは、Linux 用だけ。
{
  layers.programs.lsp-plugins.interface.platforms = [ "linux" ];
}
