# Dexed, the FM synthesizer modeled on the Yamaha DX7.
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
