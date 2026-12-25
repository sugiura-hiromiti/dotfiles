# The Home part installs Calf from nixpkgs, which builds it for Linux only.
{
  layers.programs.calf.interface.platforms = [ "linux" ];
}
