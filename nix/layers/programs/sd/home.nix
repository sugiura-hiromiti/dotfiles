# sd, the find and replace of the command line.
{
  layers.programs.sd.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.sd.active {
        home.packages = [ pkgs.sd ];
      };
    };
}
