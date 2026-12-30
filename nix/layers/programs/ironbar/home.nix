# Wayland の bar の Ironbar。入れるのは、設定だけ。
{
  layers.programs.ironbar.home = {
    xdg.configFile."ironbar" = {
      source = ./config;
      recursive = true;
    };
  };
}
