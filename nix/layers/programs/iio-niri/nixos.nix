# 加速度 sensor に合わせて Niri の output を回す iio-niri。
{
  layers.programs.iio-niri.nixos =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.programs.iio-niri;
    in
    {
      options.dotfiles.programs.iio-niri = {
        monitor = lib.mkOption {
          type = lib.types.nonEmptyStr;
          example = "eDP-1";
          description = "回す output の connector。";
        };
        pollingSensorName = lib.mkOption {
          type = lib.types.nullOr (lib.types.strMatching "[A-Za-z0-9_.-]+");
          default = null;
          example = "accel_3d";
          description = "polling でしか読めない IIO の sensor。なければ null。";
        };
      };

      config = {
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
      };
    };
}
