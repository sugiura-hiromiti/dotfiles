# iio-niri, which rotates a Niri output with the accelerometer, and the udev
# rule of the sensors that need polling.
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
          description = "Output connector to rotate.";
        };
        pollingSensorName = lib.mkOption {
          type = lib.types.nullOr (lib.types.strMatching "[A-Za-z0-9_.-]+");
          default = null;
          example = "accel_3d";
          description = "IIO sensor requiring the polling workaround, or null when unnecessary.";
        };
      };

      config = lib.mkIf config.dotfiles.programs.iio-niri.active {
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
