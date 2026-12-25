# Cardinal, the modular synthesizer, based on VCV Rack.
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
