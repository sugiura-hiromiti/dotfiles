{ config, ... }:
{
  dotfiles.base = {
    boot.performanceTuning.enable = true;
    hardware.qemuGuest.enable = config.dotfiles.base.identity.deployment == "qemu";
  };
}
