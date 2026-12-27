# app の `build-installer` の script（`build.nu`）に、選ぶ元になる
# installer と、動かす program を渡したもの。
{ lib }:
{
  layers.tools.installer.values.buildInstaller =
    pkgs:
    {
      # 今ある installer の list。1 つが NixOS の構成 1 つに当たり、
      # `name`・`system`・`host`・`deployment` と、仕組みが持つ形
      # （`nix/loader/assembly.nix`）の `default` を持つ。
      installers,
      nixExecutable ? lib.getExe pkgs.nix,
      mktempExecutable ? lib.getExe' pkgs.coreutils "mktemp",
    }:
    pkgs.writeTextFile {
      name = "dotfiles-build-installer";
      executable = true;
      text = ''
        #!${lib.getExe pkgs.nushell} --no-config-file
        const INSTALLERS = "${pkgs.writeText "dotfiles-installers.json" (builtins.toJSON installers)}"
        const NIX = "${nixExecutable}"
        const JJ = "${lib.getExe pkgs.jujutsu}"
        const CP = "${lib.getExe' pkgs.coreutils "cp"}"
        const MKTEMP = "${mktempExecutable}"
        const RM = "${lib.getExe' pkgs.coreutils "rm"}"
        ${builtins.readFile ../build.nu}
      '';
      checkPhase = ''
        BUILD_INSTALLER_SCRIPT="$target" \
        ${lib.getExe pkgs.nushell} --no-config-file --commands \
        'if not (nu-check --debug $env.BUILD_INSTALLER_SCRIPT) { exit 1 }'
      '';
    };
}
