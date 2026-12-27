# GIF animation の encoder の gifski。
{
  layers.programs.gifski.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.gifski.active {
        home.packages = [ pkgs.gifski ];
      };
    };
}
