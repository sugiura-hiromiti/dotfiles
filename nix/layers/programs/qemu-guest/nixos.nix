# QEMU の仮想機械の中で動かす guest agent。
{ config, ... }:
{
  services.qemuGuest.enable = config.dotfiles.programs.qemu-guest.enable;
}
