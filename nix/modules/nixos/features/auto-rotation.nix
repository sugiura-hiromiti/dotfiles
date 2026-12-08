{ config, lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) implementFeature;
  cfg = config.dotfiles.features.autoRotation;
  validPollingSensorName =
    cfg.pollingSensorName == null || builtins.match "^[A-Za-z0-9_.-]+$" cfg.pollingSensorName != null;
in
implementFeature {
  inherit config;
  name = "autoRotation";
  imports = [ ../../shared/features/auto-rotation.nix ];

  options = {
    dotfiles = {
      features = {
        autoRotation = {
          monitor = lib.mkOption {
            type = lib.types.nullOr lib.types.nonEmptyStr;
            default = null;
            example = "eDP-1";
            description = "Output connector to rotate. Required when automatic rotation is enabled.";
          };
          pollingSensorName = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            example = "accel_3d";
            description = "IIO sensor requiring the polling workaround, or null when unnecessary.";
          };
        };
      };
    };
  };
  always.assertions = [
    {
      assertion = validPollingSensorName;
      message = "dotfiles.features.autoRotation.pollingSensorName must be null or match ^[A-Za-z0-9_.-]+$.";
    }
  ];
  implementation = {
    assertions = [
      {
        assertion = cfg.monitor != null;
        message = "dotfiles.features.autoRotation.monitor must be set when automatic rotation is enabled.";
      }
    ];
    services = {
      iio-niri = {
        enable = true;
        extraArgs = lib.optionals (cfg.monitor != null) [
          "--monitor"
          cfg.monitor
        ];
      };
      udev = {
        extraRules = lib.mkIf (cfg.pollingSensorName != null && validPollingSensorName) ''
          SUBSYSTEM=="iio", KERNEL=="iio:device*", ATTR{name}=="${cfg.pollingSensorName}", ENV{IIO_SENSOR_PROXY_TYPE}="iio-poll-accel"
        '';
      };
    };
  };
}
