# nixpkgs が build するのは、Linux 用だけ。
{
  layers.programs.bristol.interface.platforms = [ "linux" ];
}
