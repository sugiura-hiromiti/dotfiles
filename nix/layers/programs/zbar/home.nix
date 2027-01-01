# bar code と QR code を読み取る ZBar。
{ pkgs, ... }:
{
  home.packages = [ pkgs.zbar ];
}
