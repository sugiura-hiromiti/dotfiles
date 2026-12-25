# Calf, the collection of audio plugins.
{
  layers.programs.calf.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.calf.active {
        home.packages = [ pkgs.calf ];
      };
    };
}
