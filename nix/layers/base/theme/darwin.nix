{ catppuccin, ... }:
{
  layers.base.theme.darwin =
    { config, ... }:
    {
      imports = [ catppuccin.darwinModules.catppuccin ];

      catppuccin = {
        enable = true;
        autoEnable = true;
        inherit (config.dotfiles.base.theme) flavor;
        # Linux の構成を評価すると、Linux 用の theme が、
        # import-from-derivation で build される。cache があれば、
        # Mac は、それを build せずに評価できる。
        cache.enable = true;
      };
    };
}
