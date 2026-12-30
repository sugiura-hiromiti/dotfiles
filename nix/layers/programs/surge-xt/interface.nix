# nixpkgs が build するのは、Linux 用だけ。
{
  layers.programs.surge-xt.interface.platforms = [ "linux" ];
}
