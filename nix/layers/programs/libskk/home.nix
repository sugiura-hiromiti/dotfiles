# The libskk configuration of the repository (`config/`), for the SKK input of
# the input method.
{
  layers.programs.libskk.home =
    {
      config,
      lib,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.libskk.active {
        xdg.configFile."libskk" = {
          source = ./config;
          recursive = true;
        };
      };
    };
}
