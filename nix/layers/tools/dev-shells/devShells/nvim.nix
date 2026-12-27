# `nix develop .#nvim`: also what maintaining the configuration of Neovim needs.
{ config }:
{
  layers.tools.dev-shells.devShells.nvim =
    pkgs:
    config.layers.tools.dev-shells.values.shell pkgs {
      name = "dotfiles-nvim";
      packages = with pkgs; [
        luajitPackages.luarocks
        tree-sitter
      ];
    };
}
