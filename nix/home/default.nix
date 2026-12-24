{ lib, ... }:
{
  imports = [
    ../modules/home
    ((import ../lib/layer-module.nix { inherit lib; }).base ./base.nix)
  ];
}
