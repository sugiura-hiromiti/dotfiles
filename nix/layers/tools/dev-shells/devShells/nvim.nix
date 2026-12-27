# `nix develop .#nvim`。Neovim の設定を手入れするのに要るものも入っている。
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
