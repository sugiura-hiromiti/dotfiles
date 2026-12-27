# Home の部分は、Cardinal を nixpkgs から入れる。nixpkgs が build するのは、
# Linux 用だけ。
{
  layers.programs.cardinal.interface.platforms = [ "linux" ];
}
