# SKK の入力規則。add-on が使う libskk が、ここから読む。
{
  xdg.configFile."libskk" = {
    source = ./config;
    recursive = true;
  };
}
