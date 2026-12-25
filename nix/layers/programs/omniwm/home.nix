# The configuration of OmniWM, the tiling window manager of macOS (`config/`).
{
  layers.programs.omniwm.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.omniwm.active {
        xdg.configFile."omniwm/settings.toml".source = ./config/settings.toml;
      };
    };
}
