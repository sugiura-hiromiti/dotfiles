{
  layers.base.locale.nixos =
    { lib, ... }:
    {
      time.timeZone = lib.mkDefault "Asia/Tokyo";
      i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";
    };
}
