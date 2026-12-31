{
  layers.base.locale.nixos =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.dotfiles.base.locale;
    in
    {
      options.dotfiles.base.locale.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "locale と timezone を設定するかどうか。";
      };

      config = lib.mkIf cfg.enable {
        time.timeZone = lib.mkDefault "Asia/Tokyo";
        i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";
      };
    };
}
