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
          # 構成を評価すると、その platform 用の Catppuccin の theme が、
          # import-from-derivation で build される。cache があれば、Mac は、
          # それを build せずに Linux の構成を評価できる。
          cache = {
            enable = lib.mkDefault true;
          };
        };
      };
    };
}
