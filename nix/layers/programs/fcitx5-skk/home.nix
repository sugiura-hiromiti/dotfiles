# SKK の入力規則。add-on が使う libskk が、ここから読む。
{
  layers.programs.fcitx5-skk.home = {
    xdg.configFile."libskk" = {
      source = ./config;
      recursive = true;
    };
  };
}
