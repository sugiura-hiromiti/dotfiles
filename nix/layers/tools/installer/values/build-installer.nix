# The script of the app `build-installer` (`build.nu`), with the installers
# that it chooses from, and the programs that it runs.
{ lib }:
{
  layers.tools.installer.values.buildInstaller =
    pkgs:
    {
      # The installers that there are, in a list. Each is a NixOS configuration,
      # with its `name`, `system`, `host` and `deployment`, and `default`, as the
      # mechanism has it (`nix/loader/assembly.nix`).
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
