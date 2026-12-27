# command line で、文字列を検索して置換する sd。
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
