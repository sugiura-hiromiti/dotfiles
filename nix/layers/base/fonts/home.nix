{
  layers.base.fonts.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.base.fonts;
    in
    {
      options.dotfiles.base.fonts.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Home に font を入れるかどうか。";
      };

      config = lib.mkIf cfg.enable {
        home.packages = [
          pkgs.plemoljp-nf
        ];
      };
    };
}
