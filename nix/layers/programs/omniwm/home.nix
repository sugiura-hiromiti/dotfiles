# macOS の tiling window manager の OmniWM の設定（`config/`）。
{
  layers.programs.omniwm.home = {
    xdg.configFile."omniwm/settings.toml".source = ./config/settings.toml;
  };
}
