# 画面に出す keyboard の wvkbd。
{
  config,
  pkgs,
  layers,
  ...
}:
let
  inherit (layers.programs.wvkbd.values) signals;
in
{
  home.packages = [
    pkgs.wvkbd
    (pkgs.writeShellApplication {
      name = config.dotfiles.programs.wvkbd.toggle;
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
}
