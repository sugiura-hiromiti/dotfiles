# viu, the image viewer of the terminal.
{
  layers.programs.viu.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.viu.active {
        home.packages = [ pkgs.viu ];
      };
    };
}
