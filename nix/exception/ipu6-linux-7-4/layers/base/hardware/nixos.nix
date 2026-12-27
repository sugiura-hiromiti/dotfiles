# 機器の報告からカメラを見つけても、NixOS は driver を入れない。
{
  layers.base.hardware.nixos.hardware.facter.detected.camera.ipu6.enable = false;
}
