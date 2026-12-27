# audio plugin 集の Calf。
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
