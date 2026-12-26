# What the installer reads of the NixOS configuration that it installs, before
# it changes a disk. The flake gives it for each NixOS configuration, in the
# output `installerMetadata`. It stops for a configuration that the installer
# cannot install, and names every requirement that the configuration breaks.
{ lib }:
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
  passwordPath = "/persist/etc/dotfiles/password-${primary}.hash";
  runtimePath = config.dotfiles.base.paths.repository;
  persistent = config.preservation.preserveAt."/persist";
  directories = persistent.users.${primary}.directories;
  dotfiles = lib.filter (directory: directory.directory == runtimePath) directories;
  normalizedHome =
    lib.hasPrefix "/" user.home
    && user.home != "/"
    && lib.all (part: part != "" && part != "." && part != "..") (
      lib.tail (lib.splitString "/" user.home)
    );
  inherit (config.hardware.facter) reportPath;
  requirements = [
    {
      met = normalizedHome;
      message = "Installer primary home must be absolute, normalized, and non-root.";
    }
    {
      met =
        builtins.isInt user.uid && user.group != "" && builtins.isInt config.users.groups.${user.group}.gid;
      message = "Installer primary account requires explicit UID and primary-group GID.";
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
      inherit (user)
        home
        uid
        group
        isNormalUser
        extraGroups
        hashedPasswordFile
        ;
      gid = config.users.groups.${user.group}.gid;
    };
    sudoEnabled = config.security.sudo.enable;
    mutableUsers = config.users.mutableUsers;
    networkManagerEnabled = config.networking.networkmanager.enable;
    boot = {
      systemdBoot = config.boot.loader.systemd-boot.enable;
      canTouchEfiVariables = config.boot.loader.efi.canTouchEfiVariables;
      efiArch = lib.toUpper pkgs.stdenv.hostPlatform.efiArch;
    };
    preservation = {
      inherit runtimePath;
      backingPath = persistent.persistentStoragePath + (lib.head dotfiles).directory;
    };
  }
