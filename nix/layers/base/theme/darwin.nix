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
        description = "system に Catppuccin の theme を使うかどうか。";
      };

      config = lib.mkIf cfg.enable {
        catppuccin = {
          enable = lib.mkDefault true;
          autoEnable = lib.mkDefault true;
          inherit (cfg) flavor;
          # Linux の構成を評価すると、Linux 用の theme が、
          # import-from-derivation で build される。cache があれば、
          # Mac は、それを build せずに評価できる。
          cache = {
            enable = lib.mkDefault true;
          };
        };
      };
    };
}
