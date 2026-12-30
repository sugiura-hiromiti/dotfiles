# nixpkgs が build するのは、Linux 用だけ。
{
  layers.programs.cardinal.interface.platforms = [ "linux" ];
}
