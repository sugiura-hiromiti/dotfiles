{ catppuccin, ... }:
{
  layers.base.theme.nixos =
    { config, ... }:
    {
      imports = [ catppuccin.nixosModules.catppuccin ];

      catppuccin = {
        enable = true;
        autoEnable = true;
        inherit (config.dotfiles.base.theme) flavor;
        cache.enable = true;
        fcitx5 = {
          accent = "yellow";
          enableRounded = true;
        };
      };
    };
}
