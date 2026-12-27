# Home の部分は、Geonkick を nixpkgs から入れる。nixpkgs が build するのは、
# Linux 用だけ。
{
  layers.programs.geonkick.interface.platforms = [ "linux" ];
}
