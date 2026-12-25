# The Home part installs BetterDisplay from nixpkgs, which builds it for Darwin
# only.
{
  layers.programs.betterdisplay.interface.platforms = [ "darwin" ];
}
