{ catppuccin, ... }:
{
  layers.base.theme.nixos =
    { config, lib, ... }:
    {
      imports = [ catppuccin.nixosModules.catppuccin ];

      catppuccin = {
        enable = lib.mkDefault true;
        autoEnable = lib.mkDefault true;
        inherit (config.dotfiles.base.theme) flavor;
        cache.enable = lib.mkDefault true;
        fcitx5 = {
          accent = lib.mkDefault "yellow";
          enableRounded = lib.mkDefault true;
        };
      };
    };
}
