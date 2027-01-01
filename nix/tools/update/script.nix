# `update` の script。`source` にある flake と、`planFile` にある plan
# （`plan.nix`）を使う。機器の Host と deployment は、Program の `update` が書く
# `identityPath` から読む。
{
  lib,
  pkgs,
  source,
  planFile,
  identityPath,
}:
pkgs.writers.writeNu "dotfiles-update" ''
  const PLAN = "${planFile}"
  const IDENTITY = "${identityPath}"
  const SOURCE = "${source}"
  const GIT = "${lib.getExe pkgs.git}"
  const MKDIR = "${lib.getExe' pkgs.coreutils "mkdir"}"
  ${builtins.readFile ./operation.nu}
  ${builtins.readFile ./update.nu}
''
