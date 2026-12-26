# The C compiler of the platform, from the standard environment of nixpkgs:
# GCC on Linux, Clang on Darwin.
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
