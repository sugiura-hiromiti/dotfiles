{ lib, ... }:
{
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
}
