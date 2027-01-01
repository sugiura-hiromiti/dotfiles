# コードの行数を数える tokei。
{ pkgs, ... }:
{
  home.packages = [ pkgs.tokei ];
}
