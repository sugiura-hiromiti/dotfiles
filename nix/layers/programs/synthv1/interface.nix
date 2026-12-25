# The Home part installs synthv1 from nixpkgs, which builds it for Linux only.
{
  layers.programs.synthv1.interface.platforms = [ "linux" ];
}
