# installer は、disko がこれから作る script で disk を format し、
# 構成は、同じ file system を mount する。
{ layers, disko, ... }:
let
  inherit (layers.programs.disko.values) layout;
in
{
  imports = [ disko.nixosModules.disko ];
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
                swap.swapfile = {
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
}
