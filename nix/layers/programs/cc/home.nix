# platform の C compiler。nixpkgs の標準環境（stdenv）のもので、
# Linux では GCC、Darwin では Clang。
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
