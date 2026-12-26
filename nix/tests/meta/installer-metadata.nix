{
  lib,
  pkgs,
  installerModules,
}:
let
  report = ./installer/facter.json;
  evaluate =
    extra:
    lib.nixosSystem {
      system = pkgs.stdenv.hostPlatform.system;
      modules = installerModules ++ [
        {
          users.users.admin.group = "staff";
          users.groups.staff.gid = 2345;
          # The base unit `boot` sets these in a configuration of the flake.
          boot.loader = {
            systemd-boot.enable = true;
            efi.canTouchEfiVariables = false;
          };
          dotfiles.base = {
            identity = {
              host = "installer-metadata";
              deployment = "test";
              account = "admin";
            };
            users.accounts.admin = {
              uid = 1234;
              homeDirectory = "/srv/admin";
              extraGroups = [ "wheel" ];
            };
            # The installer's modules hold these units because preservation
            # reads their entries; the cases turn on only the services they
            # name.
            hardware = {
              enable = false;
              inherit report;
            };
            networking.enable = false;
            remote-access.enable = false;
          };
        }
        extra
      ];
    };
  metadataOf =
    configuration:
    import ../../installer/metadata.nix { inherit lib; } { inherit configuration report; };
  system = evaluate { };
  networkManagerSystem = evaluate { networking.networkmanager.enable = true; };
  metadata = metadataOf system;
  rejects = extra: !(builtins.tryEval (builtins.deepSeq (metadataOf (evaluate extra)) true)).success;
in
assert metadata.primaryUser.uid == 1234;
assert metadata.primaryUser.gid == 2345;
assert metadata.primaryUser.home == "/srv/admin";
assert metadata.primaryUser.hashedPasswordFile == "/persist/etc/dotfiles/password-admin.hash";
assert metadata.preservation.backingPath == "/persist/srv/admin/dotfiles";
assert metadata.preservation.runtimePath == "/srv/admin/dotfiles";
assert metadata.boot.systemdBoot && !metadata.boot.canTouchEfiVariables;
assert !metadata.mutableUsers && metadata.sudoEnabled;
assert !metadata.networkManagerEnabled;
assert (metadataOf networkManagerSystem).networkManagerEnabled;
assert lib.any (
  directory: directory.directory == "/etc/NetworkManager/system-connections"
) networkManagerSystem.config.preservation.preserveAt."/persist".directories;
assert
  system.config.boot.initrd.systemd.tmpfiles.settings.preservation."/sysroot/persist/etc".d.mode
  == "0755";
assert
  system.config.systemd.services.systemd-machine-id-commit.unitConfig.ConditionPathIsMountPoint == [
    ""
    "/persist/etc/machine-id"
  ];
assert
  system.config.systemd.services.systemd-machine-id-commit.serviceConfig.ExecStart == [
    ""
    "systemd-machine-id-setup --commit --root /persist"
  ];
assert rejects { users.mutableUsers = lib.mkForce true; };
assert rejects { users.users.admin.home = lib.mkForce "/srv/../admin"; };
assert rejects { users.users.admin.home = lib.mkForce "/"; };
assert rejects { users.users.admin.extraGroups = lib.mkForce [ ]; };
assert rejects { security.sudo.enable = lib.mkForce false; };
assert rejects { boot.loader.efi.canTouchEfiVariables = lib.mkForce true; };
assert rejects { users.users.admin.hashedPasswordFile = lib.mkForce "/wrong"; };
assert rejects { preservation.preserveAt."/persist".users.admin.directories = lib.mkForce [ ]; };
assert rejects { hardware.facter.reportPath = lib.mkForce (builtins.toFile "facter.json" "{}"); };
pkgs.runCommandLocal "installer-metadata-test" { } ''touch "$out"''
