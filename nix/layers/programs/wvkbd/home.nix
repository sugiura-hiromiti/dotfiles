# 画面に出す keyboard の wvkbd。
{ config, ... }:
let
  inherit (config.layers.programs.wvkbd.values) signals;
in
{
  layers.programs.wvkbd.home =
    {
      pkgs,
      ...
    }:
    {
      home.packages = [
        pkgs.wvkbd
        (pkgs.writeShellApplication {
          name = "osk-toggle";
          text = "exec ${(signals pkgs).toggle}";
        })
      ];
      systemd.user.services.wvkbd = {
        Unit = {
          Description = "画面に出す keyboard（wvkbd）";
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
        };
        Service = {
          ExecStart = "${pkgs.wvkbd}/bin/wvkbd-mobintl --hidden --non-exclusive --dock right --ratio 0.5";
          Restart = "on-failure";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };
}
