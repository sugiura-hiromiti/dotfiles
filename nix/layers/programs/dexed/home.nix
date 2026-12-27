# Yamaha DX7 を手本にした FM synthesizer の Dexed。
{
  layers.programs.dexed.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.dexed.active {
        home.packages = [ pkgs.dexed ];
      };
    };
}
