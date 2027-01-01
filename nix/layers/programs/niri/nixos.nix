{ config, lib, ... }:
{
  programs.niri = {
    enable = true;
    useNautilus = false;
  };
  # GUI を自動で起動しない、復旧用の boot entry。ほかは、同じ世代のまま使える。
  specialisation.no-gui.configuration = {
    system.nixos.tags = [ "no-gui" ];
    # 同じ option を、greetd が先に決めている。
    systemd.defaultUnit = lib.mkForce "multi-user.target";
    # greetd は autovt@tty1 を mask し、既定の tty1 の want を消す。復旧用の
    # prompt のために、本来の template の instance を要求する。
    systemd.targets.getty.wants = [
      "${if config.services.kmscon.enable then "kmsconvt" else "getty"}@tty1.service"
    ];
  };
}
