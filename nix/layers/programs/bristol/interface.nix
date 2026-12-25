# The Home part installs Bristol from nixpkgs, which builds it for Linux only.
{
  layers.programs.bristol.interface.platforms = [ "linux" ];
}
