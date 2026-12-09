{ lib, ... }:
{
  imports = [
    ../modules/shared/runtime.nix
    ../modules/home
    ((import ../lib/layer-module.nix { inherit lib; }).base ./base.nix)
  ];
}
