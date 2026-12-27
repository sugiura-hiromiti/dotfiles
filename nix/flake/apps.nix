{ lib }:
{ config, ... }:
let
  # What `build-installer` chooses from: the configurations that the output
  # `installers` has an ISO for (`installer.nix`).
  installers = lib.mapAttrsToList (name: one: {
    inherit name;
    inherit (one) system default;
    inherit (one.identity) host deployment;
  }) config.configurations.nixos;
in
{
  perSystem =
    { pkgs, ... }:
    {
      apps = {
        build-installer = import ../apps/build-installer {
          inherit lib pkgs installers;
        };
      };
    };
}
