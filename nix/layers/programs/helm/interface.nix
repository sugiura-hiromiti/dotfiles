# nixpkgs が build するのは、Linux 用だけ。
{
  layers.programs.helm.interface.platforms = [ "linux" ];
}
