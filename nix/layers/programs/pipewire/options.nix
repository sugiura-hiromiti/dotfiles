{ lib, ... }:
{
  proAudio.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "音楽を作るための設定（clock rate と quantum、ALSA の大きい buffer、PipeWire を JACK として使わせる `pw-jack`）にするかどうか。";
  };
}
