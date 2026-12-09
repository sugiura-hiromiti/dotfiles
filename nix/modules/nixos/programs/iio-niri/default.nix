{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.iio-niri;
in
mkProgram {
  inherit config;
  name = "iio-niri";
  description = "iio-niri, which rotates a Niri output with the accelerometer";

  options = {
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

  implementation.services = {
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
