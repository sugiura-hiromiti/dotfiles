# `nix develop`: the shell to maintain the repository in.
{ config }:
{
  layers.tools.dev-shells.devShells.default =
    pkgs: config.layers.tools.dev-shells.values.shell pkgs { name = "dotfiles-maintenance"; };
}
