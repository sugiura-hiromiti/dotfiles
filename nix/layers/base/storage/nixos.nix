# NixOS の Host の disk を、disko のために記述したもの。
# EFI system partition と、layout（`values.nix`）の subvolume を持つ btrfs の
# system partition からなる。installer は、disko がこれから作る script で
# disk を format し、構成は、同じ file system を mount する。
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
