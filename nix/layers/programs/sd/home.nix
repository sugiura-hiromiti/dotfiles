# command line で、文字列を検索して置換する sd。
{ pkgs, ... }:
{
  home.packages = [ pkgs.sd ];
}
