# Home の部分は、BetterDisplay を nixpkgs から入れる。
# nixpkgs が build するのは、Darwin 用だけ。
{
  layers.programs.betterdisplay.interface.platforms = [ "darwin" ];
}
