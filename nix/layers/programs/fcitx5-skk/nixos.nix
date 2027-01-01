# 日本語の input method の SKK。Fcitx5 の add-on として入れる。
{ pkgs, ... }:
{
  dotfiles.programs.fcitx5.inputMethods = [ "skk" ];
  i18n.inputMethod.fcitx5 = {
    addons = [ pkgs.fcitx5-skk ];
    settings.addons.skk.globalSection = {
      # `home.nix` が置く、`config/rules/custom`。
      Rule = "custom";
      PageSize = 10;
      NTriggersToShowCandWin = 0;
    };
  };
}
