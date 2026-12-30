{
  layers.base.fonts.darwin =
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
        description = "font を入れるかどうか。";
      };

      config = lib.mkIf cfg.enable {
        fonts.packages = [
          pkgs.maple-mono.NF-CN
        ];
      };
    };
}
