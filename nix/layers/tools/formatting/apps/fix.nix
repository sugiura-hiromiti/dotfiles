# `nix run .#fix` は、この道具の check が見つけるものを直す。
{ lib, config }:
{
  layers.tools.formatting.apps.fix = pkgs: {
    type = "app";
    meta.description = "deadnix・statix・treefmt で、リポジトリの file を直す";
    program = lib.getExe (
      pkgs.writeShellApplication {
        name = "dotfiles-fix";

        text = ''
          if ! root="$(${lib.getExe pkgs.jujutsu} root)"; then
            echo "dotfiles-fix は、Jujutsu の workspace で動かす。" >&2
            echo "この checkout を workspace にする command：jj git init --colocate" >&2
            exit 1
          fi
          cd "$root"

          ${lib.getExe pkgs.deadnix} --edit .
          ${lib.getExe pkgs.statix} fix .
          ${config.layers.tools.formatting.formatter pkgs}/bin/treefmt
        '';
      }
    );
  };
}
