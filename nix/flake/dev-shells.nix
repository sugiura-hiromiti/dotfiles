{ config, ... }:
let
  inherit (config.layers.tools.formatting.values) editorTools treefmt;
in
{
  perSystem =
    { pkgs, ... }:
    let
      repoMaintenancePackages = with pkgs; [
        (editorTools pkgs)
        deadnix
        nixd
        statix
        nodejs
        typescript
        typescript-language-server
        lua-language-server
        vscode-langservers-extracted
      ];
      nvimMaintenancePackages = with pkgs; [
        luajitPackages.luarocks
        tree-sitter
      ];
    in
    {
      devShells.default = pkgs.mkShell {
        name = "dotfiles-maintenance";
        inputsFrom = [ (treefmt pkgs).devShell ];
        packages = repoMaintenancePackages;
      };
      devShells.nvim = pkgs.mkShell {
        name = "dotfiles-nvim";
        inputsFrom = [ (treefmt pkgs).devShell ];
        packages = repoMaintenancePackages ++ nvimMaintenancePackages;
      };
    };
}
