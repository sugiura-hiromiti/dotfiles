# `nix develop`。このリポジトリを手入れするための shell。treefmt とその
# formatter と、editor がここの file に対して動かすものが入っている。
{ config }:
let
  inherit (config.layers.tools.formatting.values) editorTools treefmt;
in
{
  layers.tools.dev-shells.devShells.default =
    pkgs:
    pkgs.mkShell {
      name = "dotfiles-maintenance";
      inputsFrom = [ (treefmt pkgs).devShell ];
      packages = [
        (editorTools pkgs)
        pkgs.nixd
        pkgs.typescript-language-server
        pkgs.lua-language-server
        pkgs.vscode-langservers-extracted
      ];
    };
}
