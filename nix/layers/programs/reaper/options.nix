{ lib, ... }:
{
  jack.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "REAPER に、PipeWire の JACK の library を見せるかどうか。Linux だけで使える。";
  };
  theme = lib.mkOption {
    type = lib.types.enum [
      "smooth6"
      "reaclassical"
    ];
    default = "smooth6";
    description = "使う theme。";
  };
}
