# この単位の wvkbd の service に signal を送る command。構成の package から
# 作る。Feature の osk も、これを読む。input method が、keyboard を出したり
# 隠したりするため。
{
  layers.programs.wvkbd.values.signals =
    pkgs:
    let
      signal =
        name: "${pkgs.systemd}/bin/systemctl --user kill --kill-whom=main --signal=${name} wvkbd.service";
    in
    {
      show = signal "SIGUSR2";
      hide = signal "SIGUSR1";
      toggle = signal "SIGRTMIN";
    };
}
