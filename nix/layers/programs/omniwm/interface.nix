# nixpkgs が build するのは、Darwin 用だけ。
{
  layers.programs.omniwm.interface.platforms = [ "darwin" ];
}
