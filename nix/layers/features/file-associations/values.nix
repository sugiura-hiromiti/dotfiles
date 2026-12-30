# Home の構成から、分類ごとの、handler を選んでいないときに既定になる
# Program を決める。Program が、分類に、その platform で開くものを
# 登録していなければ、既定にはならない。
{ lib, ... }:
{
  layers.features.file-associations.values.automatic =
    config:
    let
      inherit (config.dotfiles) features programs;
    in
    lib.optionalAttrs features.file-associations.autoDefaults.enable (
      lib.filterAttrs (_: program: program != null && programs.${program}.active) {
        video = "mpv";
        audio = "mpv";
        image = "mpv";
        browser = features.desktop-integration.browser.selected;
        # Yazi は、xdg-terminal-exec を通して、terminal の中で開く。
        directory = if programs.terminal-exec.active then "yazi" else null;
        textEditor = "emacs";
      }
    );
}
