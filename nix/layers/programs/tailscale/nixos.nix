# VPN の Tailscale。
{
  services.tailscale.enable = true;
  preservation.preserveAt."/persist".directories = [ "/var/lib/tailscale" ];
}
