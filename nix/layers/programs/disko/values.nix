# NixOS の Host の disk の layout。`installerDisk` は、installer が、入れる先の
# disk に向ける symlink。
{
  layout = {
    partitionLabel = "dotfiles-system";
    installerDisk = "/dev/dotfiles-install-target";
    subvolumes = {
      root = "@root";
      nix = "@nix";
      persist = "@persist";
      swap = "@swap";
    };
  };
}
