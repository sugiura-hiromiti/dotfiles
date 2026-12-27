# platform の C compiler。nixpkgs の標準環境（stdenv）のもので、
# Linux では GCC、Darwin では Clang。
{
  layers.programs.cc.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.cc.active {
        home.packages = [ pkgs.stdenv.cc ];
      };
    };
}
