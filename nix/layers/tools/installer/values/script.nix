# ISO が動かす script（`install.nu`）に、これから入れる NixOS の構成
# （`target`）について知っていることと、動かす program を渡したもの。
{ lib, config }:
{
  layers.tools.installer.values.script =
    pkgs:
    {
      host,
      target,
      primaryAccount,
      # 構成を持つ flake の source。
      source,
      # source の中で、機器の報告がある場所。
      facterRelativePath,
      efiArch,
      toolOverrides ? { },
      runtimeRoot ? "/run/dotfiles-installer",
      # base の単位 `storage` が layout を決める disk。
      targetAlias ? config.layers.base.storage.values.layout.installerDisk,
      mountRoot ? "/mnt",
    }:
    let
      tools = {
        NIX = lib.getExe pkgs.nix;
        NIX_STORE = lib.getExe' pkgs.nix "nix-store";
        FACTER = lib.getExe pkgs.nixos-facter;
        MKPASSWD = lib.getExe pkgs.mkpasswd;
        NMCLI = lib.getExe' pkgs.networkmanager "nmcli";
        RM = lib.getExe' pkgs.coreutils "rm";
        MKDIR = lib.getExe' pkgs.coreutils "mkdir";
        CP = lib.getExe' pkgs.coreutils "cp";
        CHMOD = lib.getExe' pkgs.coreutils "chmod";
        CHOWN = lib.getExe' pkgs.coreutils "chown";
        INSTALL = lib.getExe' pkgs.coreutils "install";
        MV = lib.getExe' pkgs.coreutils "mv";
        LN = lib.getExe' pkgs.coreutils "ln";
        READLINK = lib.getExe' pkgs.coreutils "readlink";
        LSBLK = lib.getExe' pkgs.util-linux "lsblk";
        MOUNTPOINT = lib.getExe' pkgs.util-linux "mountpoint";
        UMOUNT = lib.getExe' pkgs.util-linux "umount";
        NIXOS_INSTALL = lib.getExe' pkgs.nixos-install-tools "nixos-install";
        SYNC = lib.getExe' pkgs.coreutils "sync";
        POWEROFF = lib.getExe' pkgs.systemd "poweroff";
      }
      // toolOverrides;
      constants = tools // {
        HOST = host;
        TARGET = target;
        PRIMARY_ACCOUNT = primaryAccount;
        BASE_SOURCE = toString source;
        FACTER_RELATIVE_PATH = facterRelativePath;
        EFI_ARCH = efiArch;

        RUNTIME_ROOT = runtimeRoot;
        WORK_SOURCE = runtimeRoot + "/source";
        PASSWORD_HASH = runtimeRoot + "/password.hash";
        WIFI_PROFILE = runtimeRoot + "/wifi.nmconnection";
        POST_SOURCE_ROOT = runtimeRoot + "/post-facter-source";
        TARGET_ALIAS = targetAlias;
        MOUNT_ROOT = mountRoot;
      };
    in
    pkgs.writeTextFile {
      name = "dotfiles-installer-${host}";
      executable = true;
      text = ''
        #!${lib.getExe pkgs.nushell} --no-config-file
        ${lib.concatLines (
          lib.mapAttrsToList (name: value: "const ${name} = ${builtins.toJSON value}") constants
        )}
        ${builtins.readFile ../install.nu}
      '';
      checkPhase = ''
        for tool in ${lib.escapeShellArgs (lib.attrValues tools)}; do
          if ! test -x "$tool"; then
            echo "installer が動かす program を実行できない：$tool" >&2
            exit 1
          fi
        done
        ${lib.getExe pkgs.nushell} --no-config-file --commands "nu-check --debug '$target'"
      '';
    };
}
