{ catppuccin, ... }:
{
  layers.base.theme.darwin =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.dotfiles.base.theme;
    in
    {
      imports = [ catppuccin.darwinModules.catppuccin ];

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
          # Evaluating a configuration builds Catppuccin themes for its system
          # through import-from-derivation. With the cache, the Mac evaluates
          # Linux configurations without building them.
          cache = {
            enable = lib.mkDefault true;
          };
        };
      };
    };
}
