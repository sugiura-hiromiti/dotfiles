# Home の部分は、Calf を nixpkgs から入れる。nixpkgs が build するのは、
# Linux 用だけ。
{
  layers.programs.calf.interface.platforms = [ "linux" ];
}
