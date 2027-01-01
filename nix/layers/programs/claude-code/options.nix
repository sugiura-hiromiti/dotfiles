{ lib, pkgs, ... }:
{
  settings = lib.mkOption {
    # 上流の option の型。
    inherit (pkgs.formats.json { }) type;
    default = { };
    description = "Claude Code の設定。この Program の既定値に、key ごとに重ねる。";
  };
}
