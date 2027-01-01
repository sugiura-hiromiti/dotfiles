{ identity, ... }:
{
  inherit (identity) hostName;
  networkmanager.enable = true;
  dhcpcd.enable = false;
}
