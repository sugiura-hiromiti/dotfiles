# Feature の auto-rotation。画面の自動回転。iio-niri が、sensor に合わせて
# output を回す。
{
  layers.features.auto-rotation.nixos = {
    dotfiles.features.auto-rotation.requests.iio-niri = "iio-niri rotates the output with the sensor";
  };
}
