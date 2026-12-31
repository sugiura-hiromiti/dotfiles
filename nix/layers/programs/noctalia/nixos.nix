{
  layers.programs.noctalia.nixos =
    { config, ... }:
    {
      hardware.i2c.enable = config.dotfiles.programs.noctalia.ddc.enable;
    };
}
