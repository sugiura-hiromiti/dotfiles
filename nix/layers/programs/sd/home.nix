# command line で、文字列を検索して置換する sd。
{
  layers.programs.sd.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.sd ];
    };
}
