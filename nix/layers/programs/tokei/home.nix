# tokei, the counter of lines of code.
{
  layers.programs.tokei.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.tokei.active {
        home.packages = [ pkgs.tokei ];
      };
    };
}
