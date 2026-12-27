# Home の部分は、Bristol を nixpkgs から入れる。nixpkgs が build するのは、
# Linux 用だけ。
{
  layers.programs.bristol.interface.platforms = [ "linux" ];
}
