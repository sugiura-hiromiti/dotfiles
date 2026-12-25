# The Home part installs Vital from nixpkgs, which builds it for Linux only.
{
  layers.programs.vital.interface.platforms = [ "linux" ];
}
