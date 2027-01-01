# 加速度 sensor に合わせて Niri の output を回す iio-niri。
{ config, lib, ... }:
let
  cfg = config.dotfiles.programs.iio-niri;
in
{
  services = {
    iio-niri = {
      enable = true;
      extraArgs = [
        "--monitor"
        cfg.monitor
      ];
    };
    udev.extraRules = lib.mkIf (cfg.pollingSensorName != null) ''
      SUBSYSTEM=="iio", KERNEL=="iio:device*", ATTR{name}=="${cfg.pollingSensorName}", ENV{IIO_SENSOR_PROXY_TYPE}="iio-poll-accel"
    '';
  };
}
