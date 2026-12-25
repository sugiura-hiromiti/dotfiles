# The layout of the disk of a NixOS Host: the label of its system partition,
# the device that the installer points at the disk it installs to, and the
# btrfs subvolumes. `nixos.nix` describes the disk with it; the installer
# and impermanence read it too.
{
  layers.base.storage.values.layout = {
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
