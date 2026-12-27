# Home の部分は、Vital を nixpkgs から入れる。nixpkgs が build するのは、
# Linux 用だけ。
{
  layers.programs.vital.interface.platforms = [ "linux" ];
}
