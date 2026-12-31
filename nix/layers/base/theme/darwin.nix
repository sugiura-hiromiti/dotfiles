{ catppuccin, ... }:
{
  layers.base.theme.darwin =
    { config, lib, ... }:
    {
      imports = [ catppuccin.darwinModules.catppuccin ];

      catppuccin = {
        enable = lib.mkDefault true;
        autoEnable = lib.mkDefault true;
        inherit (config.dotfiles.base.theme) flavor;
        # Linux の構成を評価すると、Linux 用の theme が、
        # import-from-derivation で build される。cache があれば、
        # Mac は、それを build せずに評価できる。
        cache.enable = lib.mkDefault true;
      };
    };
}
