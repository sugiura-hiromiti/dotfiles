# `update` の script。`source` にある flake と、`planFile` にある
# plan（`plan.nix`）を使う。system は、自分の Host と deployment を、
# `identityPath` の file で名乗る。この file を書くのは、
# base の単位 `identity`。
{ lib }:
{
  layers.tools.update.values.script =
    pkgs:
    {
      source,
      planFile,
      identityPath ? "/etc/dotfiles/identity.json",
    }:
    pkgs.writeTextFile {
      name = "dotfiles-update";
      executable = true;
      text = ''
        #!${lib.getExe pkgs.nushell} --no-config-file
        const PLAN = "${planFile}"
        const IDENTITY = "${identityPath}"
        const SOURCE = "${source}"
        const GIT = "${lib.getExe pkgs.git}"
        const MKDIR = "${lib.getExe' pkgs.coreutils "mkdir"}"
        ${builtins.readFile ../operation.nu}
        ${builtins.readFile ../update.nu}
      '';
      checkPhase = ''
        UPDATE_SCRIPT="$target" \
        ${lib.getExe pkgs.nushell} --no-config-file --commands \
        'if not (nu-check --debug $env.UPDATE_SCRIPT) { exit 1 }'
      '';
    };
}
