# A shell of the repository: treefmt with its formatters, what the editors run
# on the files here, and `packages`.
{ config }:
{
  layers.tools.dev-shells.values.shell =
    pkgs:
    {
      name,
      packages ? [ ],
    }:
    let
      inherit (config.layers.tools.formatting.values) editorTools treefmt;
    in
    pkgs.mkShell {
      inherit name;
      inputsFrom = [ (treefmt pkgs).devShell ];
      packages =
        (with pkgs; [
          (editorTools pkgs)
          deadnix
          nixd
          statix
          nodejs
          typescript
          typescript-language-server
          lua-language-server
          vscode-langservers-extracted
        ])
        ++ packages;
    };
}
