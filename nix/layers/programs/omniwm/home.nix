# macOS の tiling window manager の OmniWM の設定（`config/`）。
{
  layers.programs.omniwm.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.omniwm.active {
        xdg.configFile."omniwm/settings.toml".source = ./config/settings.toml;
      };
    };
}
