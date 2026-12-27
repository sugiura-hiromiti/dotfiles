# `automatic` は、file-associations の分類ごとに、handler を選んでいないときに
# 既定になる Program。その Program が効いている間だけ、既定になる。
# Home の構成を受け取る関数で、両方の platform の adapter が読む。
# ある分類に、その platform で開くものを何も登録していない Program は、
# そこでは既定にならない。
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
