{ lib, ... }:
{
  imports = [
    ((import ../lib/layer-module.nix { inherit lib; }).base ./base.nix)
  ];
}
