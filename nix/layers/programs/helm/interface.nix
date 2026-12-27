# Home の部分は、Helm を nixpkgs から入れる。nixpkgs が build するのは、
# Linux 用だけ。
{
  layers.programs.helm.interface.platforms = [ "linux" ];
}
