# app の `build-installer` の script（`build.nu`）に、選ぶ元になる
# installer と、動かす program を渡したもの。
{
  lib,
  pkgs,
  # 今ある installer の list。1 つが NixOS の構成 1 つに当たり、
  # `name`・`system`・`host`・`deployment` と、仕組み
  # （`nix/loader/default.nix`）の `default` を持つ。
  installers,
  nixExecutable ? lib.getExe pkgs.nix,
}:
pkgs.writers.writeNu "dotfiles-build-installer" ''
  const INSTALLERS = "${pkgs.writeText "dotfiles-installers.json" (builtins.toJSON installers)}"
  const NIX = "${nixExecutable}"
  const JJ = "${lib.getExe pkgs.jujutsu}"
  ${builtins.readFile ./build.nu}
''
