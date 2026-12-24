{ lib, ... }:
{
  imports = import ../../lib/module-tree.nix { inherit lib; } [
    ../shared
    ./.
  ];
}
