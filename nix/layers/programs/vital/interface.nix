# nixpkgs が build するのは、Linux 用だけ。
{
  layers.programs.vital.interface.platforms = [ "linux" ];
}
