# Automatic screen rotation: iio-niri turns the output with the sensor.
{
  layers.features.auto-rotation.nixos = {
    dotfiles.features.auto-rotation.requests.iio-niri = "iio-niri rotates the output with the sensor";
  };
}
