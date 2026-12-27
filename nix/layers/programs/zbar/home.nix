# bar code と QR code を読み取る ZBar。
{
  layers.programs.zbar.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.zbar.active {
        home.packages = [ pkgs.zbar ];
      };
    };
}
