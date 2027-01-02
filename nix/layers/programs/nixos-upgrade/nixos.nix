# 毎日、GitHub の `main` の構成に切り替える、NixOS の自動更新。
{ identity, ... }:
{
  system.autoUpgrade = {
    enable = true;
    allowReboot = true;
    flake = "github:sugiura-hiromiti/dotfiles#${identity.name}";
  };
}
