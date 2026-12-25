# The Ironbar configuration of the repository (`config/`).
{
  layers.programs.ironbar.home =
    { config, lib, ... }:
    {
      config = lib.mkIf config.dotfiles.programs.ironbar.active {
        xdg.configFile."ironbar" = {
          source = ./config;
          recursive = true;
        };
      };
    };
}
