{ lib, pkgs, ... }:
{
  settings = lib.mkOption {
    # 上流の option の型のうち、attribute set の形。
    inherit (pkgs.formats.toml { }) type;
    default = { };
    description = "Noctalia の設定。この Program の既定値に、key ごとに重ねる。";
  };
}
