# bar code と QR code を読み取る ZBar。
{
  layers.programs.zbar.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [ pkgs.zbar ];
    };
}
