{
  catppuccin,
  identity,
  layers,
  ...
}:
{
  imports = [ catppuccin.nixosModules.catppuccin ];
  catppuccin = {
    enable = true;
    flavor = layers.programs.catppuccin.values.flavorOf identity;
    autoEnable = true;
    cache.enable = true;
  };
}
