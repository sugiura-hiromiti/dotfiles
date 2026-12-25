# The impermanent root of a NixOS Host: at every boot, before the root is
# mounted, the initrd replaces the root subvolume of the layout of the base
# unit `storage` with an empty one. What a boot keeps is in the other
# subvolumes.
{ config, ... }:
let
  inherit (config.layers.base.storage.values) layout;
in
{
  layers.base.impermanence.nixos =
    { lib, pkgs, ... }:
    let
      mountPoint = "/run/impermanence-root";
      root = "${mountPoint}/${layout.subvolumes.root}";
      selectRootDevice = pkgs.writeShellApplication {
        name = "impermanence-root-device";
        runtimeInputs = [ pkgs.util-linux ];
        text = builtins.readFile ./root-device.sh;
      };
    in
    {
      config = {
        fileSystems."/nix".neededForBoot = true;
        fileSystems."/persist".neededForBoot = true;
        boot.initrd = {
          supportedFilesystems = [ "btrfs" ];
          systemd = {
            additionalUpstreamUnits = [ "systemd-udev-settle.service" ];
            services.impermanence-reset = {
              # Initrd cleanup stops udev-settle before switching root. Requiring
              # it would propagate that stop through this service to sysroot.mount.
              wants = [ "systemd-udev-settle.service" ];
              after = [ "systemd-udev-settle.service" ];
              requiredBy = [ "sysroot.mount" ];
              before = [ "sysroot.mount" ];
              unitConfig.DefaultDependencies = false;
              path = [
                selectRootDevice
                pkgs.btrfs-progs
                pkgs.util-linux
                pkgs.coreutils
              ];
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
              };
              script = ''
                set -euo pipefail
                device=$(impermanence-root-device ${lib.escapeShellArg layout.partitionLabel})
                mkdir -p ${mountPoint}
                mount -t btrfs -o subvolid=5 "$device" ${mountPoint}
                trap 'umount ${mountPoint}' EXIT
                if [ -e ${root} ]; then
                  btrfs subvolume delete --recursive --commit-after ${root}
                fi
                btrfs subvolume create ${root}
              '';
            };
          };
        };
      };
    };
}
