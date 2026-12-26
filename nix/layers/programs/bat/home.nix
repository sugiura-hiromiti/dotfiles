# bat, cat with syntax highlighting and Git integration.
{
  layers.programs.bat.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.dotfiles.programs.bat.active {
        home.packages = [ pkgs.bat ];
      };
    };
}
