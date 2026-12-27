# VCV Rack を元にした modular synthesizer の Cardinal。
{
  layers.programs.cardinal.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.cardinal.active {
        home.packages = [ pkgs.cardinal ];
      };
    };
}
