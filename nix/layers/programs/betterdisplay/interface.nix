# nixpkgs が build するのは、Darwin 用だけ。
{
  layers.programs.betterdisplay.interface.platforms = [ "darwin" ];
}
