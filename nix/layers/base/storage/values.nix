# NixOS の Host の disk の layout。system partition の label と、
# installer が入れる先の disk に向ける device と、btrfs の subvolume を持つ。
# `nixos.nix` は、これで disk を記述する。installer と impermanence も、
# これを読む。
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
