# input method の SKK 入力に使う、libskk の設定。
{
  layers.programs.libskk.home = {
    xdg.configFile."libskk" = {
      source = ./config;
      recursive = true;
    };
  };
}
