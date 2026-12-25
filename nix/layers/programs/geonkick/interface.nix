# The Home part installs Geonkick from nixpkgs, which builds it for Linux only.
{
  layers.programs.geonkick.interface.platforms = [ "linux" ];
}
