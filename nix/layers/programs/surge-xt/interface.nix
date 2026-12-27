# Home の部分は、Surge XT を nixpkgs から入れる。nixpkgs が build するのは、
# Linux 用だけ。
{
  layers.programs.surge-xt.interface.platforms = [ "linux" ];
}
