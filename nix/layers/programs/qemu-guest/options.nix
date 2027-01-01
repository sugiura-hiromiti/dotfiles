{ lib, ... }:
{
  enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "guest agent を動かすかどうか。QEMU で動く deployment だけで動かす。";
  };
}
