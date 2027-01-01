{
  catppuccin,
  identity,
  layers,
  ...
}:
{
  imports = [ catppuccin.darwinModules.catppuccin ];
  catppuccin = {
    enable = true;
    flavor = layers.programs.catppuccin.values.flavorOf identity;
    autoEnable = true;
    # Linux の構成を評価すると、Linux 用の theme が、
    # import-from-derivation で build される。cache があれば、
    # Mac は、それを build せずに評価できる。
    cache.enable = true;
  };
}
