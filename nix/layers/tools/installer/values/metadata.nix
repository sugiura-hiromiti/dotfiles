# What the installer reads of the NixOS configuration that it installs, before
# it changes a disk. The flake gives it for each NixOS configuration, in the
# output `installerMetadata`. It stops for a configuration that the installer
# cannot install, and names every requirement that the configuration breaks.
# All requirements stand here but those that only the running installer can
# check (`validate-metadata` in `install.nu`).
{ lib }:
{
  layers.tools.installer.values.metadata =
    {
      # The NixOS configuration, as `nixosSystem` returns it.
      configuration,
      # The file where the installer puts its report of the machine, in the source
      # of the configuration.
      report,
    }:
    let
      inherit (configuration) config pkgs;
      # The account whose dotfiles directory the installer fills.
      primary = config.dotfiles.base.identity.account;
      user = config.users.users.${primary};
      inherit (config.users.groups.${user.group}) gid;
      passwordPath = "/persist/etc/dotfiles/password-${primary}.hash";
      inherit (config.dotfiles.base.paths) repository;
      persistent = config.preservation.preserveAt."/persist";
      directories = persistent.users.${primary}.directories;
      dotfiles = lib.filter (directory: directory.directory == repository) directories;
      # Whether `path` is absolute, without an empty, `.` or `..` part. The root
      # directory has an empty one.
      isNormalized =
        path:
        lib.hasPrefix "/" path
        && lib.all (part: part != "" && part != "." && part != "..") (lib.tail (lib.splitString "/" path));
      inherit (config.hardware.facter) reportPath;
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
          # The configuration may read a copy of the file, so the contents count.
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
        # Where the disk holds the dotfiles directory.
        preservation.backingPath = persistent.persistentStoragePath + repository;
      };
}
