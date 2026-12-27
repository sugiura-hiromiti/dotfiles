# このリポジトリにある、Ironbar の設定（`config/`）。
{
  layers.programs.ironbar.home = {
    xdg.configFile."ironbar" = {
      source = ./config;
      recursive = true;
    };
  };
}
