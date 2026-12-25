# The Home part installs Cardinal from nixpkgs, which builds it for Linux only.
{
  layers.programs.cardinal.interface.platforms = [ "linux" ];
}
