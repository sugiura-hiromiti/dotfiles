# C compiler。Linux では GCC、Darwin では Clang。
{ pkgs, ... }:
{
  home.packages = [ pkgs.stdenv.cc ];
}
