# Yamaha DX7 を手本にした FM synthesizer の Dexed。
{
  layers.programs.dexed.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.dexed ];
    };
}
