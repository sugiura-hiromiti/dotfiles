# 日本語の input method の SKK。Fcitx5 の add-on として入れる。
{
  layers.programs.fcitx5-skk.nixos =
    { pkgs, ... }:
    {
      dotfiles.base.input-method = {
        inputMethods = [ "skk" ];
        addons.skk = {
          package = pkgs.fcitx5-skk;
          globalSection = {
            # `home.nix` が置く、`config/rules/custom`。
            Rule = "custom";
            PageSize = 10;
            NTriggersToShowCandWin = 0;
          };
        };
      };
    };
}
