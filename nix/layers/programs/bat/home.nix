# cat に、構文の highlight と Git との連携を加えた bat。
{ pkgs, ... }:
{
  home.packages = [ pkgs.bat ];
}
