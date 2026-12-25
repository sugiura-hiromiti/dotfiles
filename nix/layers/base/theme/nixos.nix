{ catppuccin, ... }:
{
  layers.base.theme.nixos =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.dotfiles.base.theme;
    in
    {
      imports = [ catppuccin.nixosModules.catppuccin ];

      options.dotfiles.base.theme.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to configure baseline system theming.";
      };

      config = lib.mkIf cfg.enable {
        catppuccin = {
          enable = lib.mkDefault true;
          autoEnable = lib.mkDefault true;
          inherit (cfg) flavor;
          cache = {
            enable = lib.mkDefault true;
          };
          fcitx5 = {
            accent = lib.mkDefault "yellow";
            enableRounded = lib.mkDefault true;
          };
        };
      };
    };
}
