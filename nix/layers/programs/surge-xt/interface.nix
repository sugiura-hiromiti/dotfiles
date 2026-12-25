# The Home part installs Surge XT from nixpkgs, which builds it for Linux only.
{
  layers.programs.surge-xt.interface.platforms = [ "linux" ];
}
