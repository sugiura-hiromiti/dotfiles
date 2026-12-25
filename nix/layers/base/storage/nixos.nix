# The disk of a NixOS Host, for disko: an EFI system partition and a btrfs
# system partition with the subvolumes of the layout (`values.nix`). The
# installer formats the disk with the script that disko makes of it, and the
# configuration mounts the same file systems.
{ config, disko, ... }:
let
  inherit (config.layers.base.storage.values) layout;
in
{
  layers.base.storage.nixos = {
    imports = [ disko.nixosModules.disko ];
    disko.enableConfig = true;
    disko.devices.disk.main = {
      type = "disk";
      device = layout.installerDisk;
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "512M";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
            };
          };
          system = {
            label = layout.partitionLabel;
            size = "100%";
            content = {
              type = "btrfs";
              subvolumes = {
                ${layout.subvolumes.root}.mountpoint = "/";
                ${layout.subvolumes.nix}.mountpoint = "/nix";
                ${layout.subvolumes.persist}.mountpoint = "/persist";
                ${layout.subvolumes.swap} = {
                  mountpoint = "/swap";
                  swap = {
                    swapfile = {
                      size = "32G";
                      priority = 0;
                    };
                  };
                };
              };
            };
          };
        };
      };
    };
  };
}
