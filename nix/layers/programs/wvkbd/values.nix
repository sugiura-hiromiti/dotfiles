# wvkbd の service に signal を送る command。
{
  signals =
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
