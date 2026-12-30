# C compiler。Linux では GCC、Darwin では Clang。
{
  layers.programs.cc.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.stdenv.cc ];
    };
}
