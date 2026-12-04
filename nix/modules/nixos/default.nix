{ lib, ... }:
{
  imports = [
    ../shared/runtime.nix
  ]
  ++ import ../../lib/module-tree.nix { inherit lib; } [
    ../shared
    ./.
  ];
}
