# Home の部分は、synthv1 を nixpkgs から入れる。nixpkgs が build するのは、
# Linux 用だけ。
{
  layers.programs.synthv1.interface.platforms = [ "linux" ];
}
