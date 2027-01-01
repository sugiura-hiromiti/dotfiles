# 電力の profile を切り替える power-profiles-daemon。
{
  services.power-profiles-daemon.enable = true;
  preservation.preserveAt."/persist".directories = [ "/var/lib/power-profiles-daemon" ];
}
