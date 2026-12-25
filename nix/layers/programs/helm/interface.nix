# The Home part installs Helm from nixpkgs, which builds it for Linux only.
{
  layers.programs.helm.interface.platforms = [ "linux" ];
}
