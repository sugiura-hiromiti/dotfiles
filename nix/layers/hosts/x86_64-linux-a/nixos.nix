{ config, ... }:
let
  inherit (config.layers.hosts.x86_64-linux-a.values) display hostName;
in
{
  layers.hosts.x86_64-linux-a.nixos =
    { config, ... }:
    {
      dotfiles = {
        programs = {
          hazkey.enable = true;
          iio-niri = {
            monitor = display;
            pollingSensorName = "accel_3d";
          };
        };
        base = {
          boot.performanceTuning.enable = true;
          hardware.report = ./deployments + "/${config.dotfiles.base.identity.deployment}/facter.json";
          networking = { inherit hostName; };
          users.accounts.a = {
            uid = 1000;
            extraGroups = [
              "networkmanager"
              "wheel"
              "inputs"
            ];
          };
        };
      };
    };
}
