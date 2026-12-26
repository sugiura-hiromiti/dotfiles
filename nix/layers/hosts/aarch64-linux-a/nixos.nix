{ config, ... }:
let
  inherit (config.layers.hosts.aarch64-linux-a.values) hostName;
in
{
  layers.hosts.aarch64-linux-a.nixos =
    { config, ... }:
    let
      inherit (config.dotfiles.base.identity) deployment;
    in
    {
      dotfiles.base = {
        boot.performanceTuning.enable = true;
        hardware = {
          report = ./deployments + "/${deployment}/facter.json";
          qemuGuest.enable = deployment == "qemu";
        };
        networking = { inherit hostName; };
        users.accounts.a = {
          uid = 1000;
          extraGroups = [
            "networkmanager"
            "wheel"
            "inputs"
          ];
          authorizedKeys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM8t5TzxjrjRbwyCUZLKrYAK8Yl1g5qmolDF/cHUq0ro android"
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID/SVDZ/Jc53n3NbfQMadDpq5cmtRvjBzLXrVE8NzW1m ios"
          ];
        };
      };
    };
}
