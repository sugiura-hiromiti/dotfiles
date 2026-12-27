# NixOS の Host の、起動のたびに空になる root。root を mount する前に、
# initrd が、base の単位 `storage` の layout にある root の subvolume を、
# 空のものに置き換える。起動をまたいで残すものは、ほかの subvolume にある。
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
              # initrd の後片付けは、root を切り替える前に udev-settle を
              # 止める。`requires` にすると、それがこの service を通して
              # sysroot.mount に及び、sysroot.mount も止まる。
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
