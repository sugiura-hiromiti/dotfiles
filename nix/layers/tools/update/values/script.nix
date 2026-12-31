# `update` の script。`source` にある flake と、`planFile` にある plan
# （`plan.nix`）を使う。機器の Host と deployment は、base の単位 `identity`
# が書く `identityPath` から読む。
{ lib }:
{
  layers.tools.update.values.script =
    pkgs:
    {
      source,
      planFile,
      identityPath ? "/etc/dotfiles/identity.json",
    }:
    pkgs.writers.writeNu "dotfiles-update" ''
      const PLAN = "${planFile}"
      const IDENTITY = "${identityPath}"
      const SOURCE = "${source}"
      const GIT = "${lib.getExe pkgs.git}"
      const MKDIR = "${lib.getExe' pkgs.coreutils "mkdir"}"
      ${builtins.readFile ../operation.nu}
      ${builtins.readFile ../update.nu}
    '';
}
