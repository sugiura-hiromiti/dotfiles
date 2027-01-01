# 日本語の input method の Hazkey。
{ lib, nix-hazkey, ... }:
{
  imports = [ nix-hazkey.nixosModules.hazkey ];

  services.hazkey.enable = true;
  dotfiles.programs.fcitx5.inputMethods = lib.mkBefore [ "hazkey" ];
}
