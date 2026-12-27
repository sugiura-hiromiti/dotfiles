# `nix develop`。このリポジトリを手入れするための shell。
{ config }:
{
  layers.tools.dev-shells.devShells.default =
    pkgs: config.layers.tools.dev-shells.values.shell pkgs { name = "dotfiles-maintenance"; };
}
