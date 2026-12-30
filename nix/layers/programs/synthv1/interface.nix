# nixpkgs が build するのは、Linux 用だけ。
{
  layers.programs.synthv1.interface.platforms = [ "linux" ];
}
