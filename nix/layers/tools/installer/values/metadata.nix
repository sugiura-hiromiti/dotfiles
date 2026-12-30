# installer が、disk を変える前に、これから入れる NixOS の構成について
# 読むもの。installer で入れられない構成では、評価が止まり、満たしていない
# 条件をすべて挙げる。動いている installer にしか確かめられない条件だけは、
# `install.nu` の `validate-metadata` にある。
{ lib }:
{
  layers.tools.installer.values.metadata =
    {
      # `nixosSystem` が返す、NixOS の構成。
      configuration,
      # installer が、機器の報告を書く file。構成の source の中にある。
      report,
    }:
    let
      inherit (configuration) config pkgs;
      # installer が、dotfiles の directory の中身を入れる account。
      primary = config.dotfiles.base.identity.account;
      user = config.users.users.${primary};
      inherit (config.users.groups.${user.group}) gid;
      passwordPath = "/persist/etc/dotfiles/password-${primary}.hash";
      inherit (config.dotfiles.base.paths) repository;
      persistent = config.preservation.preserveAt."/persist";
      directories = persistent.users.${primary}.directories;
      dotfiles = lib.filter (directory: directory.directory == repository) directories;
      # `path` が、空の部分も、`.` や `..` の部分もない、絶対 path かどうか。
      # root の directory には、空の部分がある。
      isNormalized =
        path:
        lib.hasPrefix "/" path
        && lib.all (part: part != "" && part != "." && part != "..") (lib.tail (lib.splitString "/" path));
      inherit (config.hardware.facter) reportPath;
      # message は、installer が kernel の console に出す。その font には
      # 日本語の文字がないので、英語で書く。
      requirements = [
        {
          met = isNormalized user.home && user.home != "/root";
          message = "Installer primary home must be absolute and normalized, and neither / nor /root.";
        }
        {
          met = builtins.isInt user.uid && user.uid > 0;
          message = "Installer primary account requires an explicit UID above 0.";
        }
        {
          met = user.group != "" && builtins.isInt gid && gid >= 0;
          message = "Installer primary account requires a primary group with an explicit GID, not below 0.";
        }
        {
          met = user.isNormalUser && lib.elem "wheel" user.extraGroups && config.security.sudo.enable;
          message = "Installer primary account must be a normal wheel user with sudo enabled.";
        }
        {
          met = !config.users.mutableUsers && user.hashedPasswordFile == passwordPath;
          message = "Installer requires immutable users and the canonical persistent password file.";
        }
        {
          met = config.boot.loader.systemd-boot.enable && !config.boot.loader.efi.canTouchEfiVariables;
          message = "Installer requires systemd-boot with the removable fallback EFI loader.";
        }
        {
          met =
            config.preservation.enable
            && persistent.persistentStoragePath == "/persist"
            && builtins.length dotfiles == 1;
          message = "Installer requires the primary dotfiles directory preserved under /persist.";
        }
        {
          met = isNormalized repository;
          message = "Installer requires an absolute and normalized path of the dotfiles directory.";
        }
        {
          met = config.boot.initrd.systemd.services ? impermanence-reset;
          message = "Installer requires impermanent root.";
        }
        {
          # 構成は、file の写しを読むこともあるので、中身で比べる。
          met = reportPath != null && builtins.readFile reportPath == builtins.readFile report;
          message = "Installer requires the canonical deployment facter report.";
        }
      ];
      broken = lib.filter (requirement: !requirement.met) requirements;
    in
    lib.throwIf (broken != [ ]) (lib.concatMapStringsSep "\n" (requirement: requirement.message) broken)
      {
        primaryUser = {
          name = primary;
          inherit gid;
          inherit (user) uid hashedPasswordFile;
        };
        networkManagerEnabled = config.networking.networkmanager.enable;
        boot.efiArch = lib.toUpper pkgs.stdenv.hostPlatform.efiArch;
        # disk の中で、dotfiles の directory がある場所。
        preservation.backingPath = persistent.persistentStoragePath + repository;
      };
}
