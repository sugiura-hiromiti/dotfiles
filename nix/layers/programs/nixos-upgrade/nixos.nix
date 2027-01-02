# 毎日、GitHub の `main` の構成に切り替える、NixOS の自動更新。
{ identity, ... }:
{
  system.autoUpgrade = {
    enable = true;
    allowReboot = true;
    flake = "github:sugiura-hiromiti/dotfiles#${identity.name}";
  };
  # 眠りから覚めた直後は、network がつながる前に始まって失敗するので、5 分おきに、
  # 5 回まで試す。やり直すのは、nix が失敗したとき（`1`）だけ。構成を切り替えた
  # 後の失敗（`4` など）もやり直すと、`switch` が失敗の記録を消すので、回数の
  # 上限が効かない。
  systemd.services.nixos-upgrade = {
    unitConfig = {
      StartLimitBurst = 5;
      StartLimitIntervalSec = "6h";
    };
    serviceConfig = {
      RestartForceExitStatus = 1;
      RestartSec = "5min";
    };
  };
}
