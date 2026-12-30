# nixpkgs が build するのは、Linux 用だけ。
{
  layers.programs.geonkick.interface.platforms = [ "linux" ];
}
