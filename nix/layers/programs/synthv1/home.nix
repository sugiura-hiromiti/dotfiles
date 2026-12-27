# 減算方式の polyphonic synthesizer の synthv1。
{
  layers.programs.synthv1.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.synthv1.active {
        home.packages = [ pkgs.synthv1 ];
      };
    };
}
